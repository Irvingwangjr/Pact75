"""Write a private daily acquisition report. No metrics are printed to the terminal."""

import argparse
import json
import os
import re
import tempfile
from collections import Counter
from datetime import date, datetime, time, timedelta, timezone
from pathlib import Path
from urllib.request import Request, build_opener
from zoneinfo import ZoneInfo

import youtube_api
from analytics import campaigns

ROOT = Path(__file__).resolve().parent
SHANGHAI = ZoneInfo("Asia/Shanghai")
SOURCES = ("youtube", "tiktok", "instagram", "direct", "other")
PLACEMENTS = ("header", "hero", "closing", "footer")
APP_EVENTS = ("app_launched", "pact_signed", "day_stamped", "north_star_day7", "purchase_succeeded")


def report_day(value, now):
    today = now.astimezone(SHANGHAI).date()
    if not value:
        return today - timedelta(days=1)
    day = date.fromisoformat(value)
    if day.isoformat() != value or day >= today:
        raise ValueError("Expected a completed local day")
    return day


def bounds(day):
    def midnight(d):
        start = datetime.combine(d, time.min, SHANGHAI).astimezone(timezone.utc)
        return f"toDateTime('{start:%Y-%m-%d %H:%M:%S}', 'UTC')"

    return f"timestamp >= {midnight(day)} AND timestamp < {midnight(day + timedelta(days=1))}"


def posthog(sql):
    project = os.environ["POSTHOG_PROJECT_ID"]
    if not re.fullmatch("[1-9][0-9]*", project):
        raise ValueError("Invalid project ID")
    body = {"query": {"kind": "HogQLQuery", "query": sql}}
    request = Request(f"https://us.posthog.com/api/projects/{project}/query/",
                      data=json.dumps(body).encode(),
                      headers={"Authorization": "Bearer " + os.environ["POSTHOG_QUERY_KEY"],
                               "Content-Type": "application/json"})
    with build_opener(youtube_api.NoRedirect()).open(request, timeout=45) as response:
        data = json.load(response)
    if (data.get("error") or data.get("hasMore") or data.get("is_partial")
            or (data.get("query_status") or {}).get("complete") is False
            or not isinstance(data.get("results"), list)):
        raise ValueError("Invalid or incomplete result")
    return data["results"]


def names(values):
    # Never put incoming URL values or arbitrary manifest data in a query.
    if not all(re.fullmatch(r"[a-zA-Z0-9_-]{1,96}", value) for value in values):
        raise ValueError("Unexpected label")
    return ", ".join(f"'{value}'" for value in values)


def campaign_labels(source):
    labels = {"profile", "none", "other"}
    for path in source.glob("campaigns/*/manifest.json"):
        slug = re.sub(r"^\d{4}-\d{2}-\d{2}_", "", path.parent.name)
        if re.fullmatch("[a-z0-9_-]{1,96}", slug):
            labels.add(slug)
    return sorted(labels)


def web_query(day, labels):
    # One document load = one random ID. Match only later clicks in this same day.
    placement_times = ", ".join(
        f"maxIf(timestamp, event = 'web_testflight_click' AND properties.placement = '{name}') AS t_{name}"
        for name in PLACEMENTS)
    clicked = ", ".join(f"countIf(t_{name} > arrival)" for name in PLACEMENTS)
    return f"""
SELECT src, campaign_tag, count(), countIf(last_click > arrival), {clicked}
FROM (
    SELECT distinct_id,
        minIf(timestamp, event = 'web_landing') AS arrival,
        maxIf(timestamp, event = 'web_testflight_click') AS last_click,
        argMinIf(CASE WHEN properties.source IN ({names(SOURCES)}) THEN properties.source
                      ELSE 'other' END, timestamp, event = 'web_landing') AS src,
        argMinIf(CASE WHEN properties.campaign IS NULL OR properties.campaign = '' THEN 'none'
                      WHEN properties.campaign IN ({names(labels)}) THEN properties.campaign
                      ELSE 'other' END, timestamp, event = 'web_landing') AS campaign_tag,
        {placement_times}
    FROM events
    WHERE {bounds(day)} AND event IN ('web_landing', 'web_testflight_click')
      AND properties.$lib = 'pact75-web-http'
      AND distinct_id != ''
    GROUP BY distinct_id
    HAVING countIf(event = 'web_landing') > 0
) AS landings
GROUP BY src, campaign_tag
LIMIT 5000"""


def app_query(day):
    return f"""
SELECT event, uniqExact(distinct_id)
FROM events
WHERE {bounds(day)} AND event IN ({names(APP_EVENTS)})
  AND properties.$lib = 'pact75-swift-http'
  AND distinct_id LIKE 'anon-%' AND distinct_id != 'anon-'
GROUP BY event
LIMIT 10"""


def number(value):
    if type(value) not in (str, int) or not re.fullmatch(r"[0-9]+", str(value)):
        raise ValueError("Invalid counter")
    return int(value)


def web(day, source):
    labels = campaign_labels(source)
    rows = posthog(web_query(day, labels))
    groups, placements = {}, Counter()
    if len(rows) >= 5000:
        raise ValueError("Possibly truncated")
    for src, campaign, *metrics in rows:
        landed, clicked, *buttons = map(number, metrics)
        if (src not in SOURCES or campaign not in labels or (src, campaign) in groups
                or len(buttons) != len(PLACEMENTS) or max(buttons) > clicked or clicked > landed):
            raise ValueError("Invalid landing totals")
        groups[src, campaign] = (landed, clicked)
        placements.update(dict(zip(PLACEMENTS, buttons)))

    def row(src, campaign, landed, clicked):
        rate = f"{clicked / landed:.1%}" if landed else "—"
        return f"| {src} | {campaign} | {landed} | {clicked} | {rate} |"

    lines = ["| 来源 | 活动 | 落地次数 | 点击过 TestFlight 的落地次数 | 点击率 |",
             "| --- | --- | ---: | ---: | ---: |"]
    for src in SOURCES:
        for key in sorted(groups):
            if key[0] == src:
                lines.append(row(*key, *groups[key]))
    lines.append(row("合计", "全部", sum(a for a, _ in groups.values()), sum(b for _, b in groups.values())))
    lines += ["", "| 按钮位置 | 点击过该位置的落地次数 |", "| --- | ---: |",
              *(f"| {k} | {placements[k]} |" for k in PLACEMENTS), "",
              "同一次落地可点击多处，位置统计不可相加。"]
    return lines


def app(day):
    values = Counter()
    for event, count in posthog(app_query(day)):
        if event not in APP_EVENTS or event in values:
            raise ValueError("Invalid event totals")
        values[event] = number(count)
    return ["| App 事件 | 独立匿名安装 ID 数 |", "| --- | ---: |",
            *(f"| {event} | {values[event]} |" for event in APP_EVENTS)]


def youtube(source):
    config = json.loads((source / "accounts.yaml").read_text(encoding="utf-8"))
    channel = config["youtube"]["channel_id"]
    if config.get("enabled") is not True or not channel or youtube_api.verify_channel(config)["id"] != channel:
        raise ValueError("Channel unavailable")
    state = Path(os.getenv("GROWTH_STATE_DIR") or source).resolve()
    ids = sorted(campaigns(source, state, config))
    counts = {}
    for offset in range(0, len(ids), 50):
        batch = ids[offset:offset + 50]
        response = youtube_api.youtube_get(
            "videos", part="snippet,status,statistics", id=",".join(batch),
            fields="items(id,snippet(channelId),status(privacyStatus),statistics(viewCount))")
        for item in response["items"]:
            if (item["id"] in batch and item["status"]["privacyStatus"] == "public"
                    and item["snippet"]["channelId"] == channel):
                counts[item["id"]] = number(item["statistics"]["viewCount"])
    if not counts:
        return ["unavailable（没有可核对的公开影片）"]
    return ["| 公开 Shorts | 累计播放 |", "| --- | ---: |",
            *(f"| [{vid}](https://youtube.com/shorts/{vid}) | {counts[vid]} |" for vid in sorted(counts)),
            f"| 合计（{len(counts)} 条） | {sum(counts.values())} |"]


def section(configured, collect):
    if not configured:
        return ["unavailable（未配置）"]
    try:
        return collect()
    except Exception:
        # Suppress third-party exception messages, response bodies and API credentials.
        return ["unavailable（查询或校验失败）"]


def report(day, source=ROOT):
    configured = os.getenv("POSTHOG_PROJECT_ID") and os.getenv("POSTHOG_QUERY_KEY")
    visits = section(configured, lambda: web(day, source))
    events = section(configured, lambda: app(day))
    videos = section(os.getenv("YOUTUBE_OAUTH_JSON"), lambda: youtube(source))
    now = datetime.now(SHANGHAI)
    return "\n".join([
        f"# 增长日报 · {day}（Asia/Shanghai）", "",
        "## 官网落地与 TestFlight 点击", "", *visits, "",
        "每次页面加载对应一个随机会话 ID，刷新另计。独立访客数（UV）未知。"
        "只计当天先落地后点击的会话，重复点击只计一次。点击率为点击落地次数除以落地次数。"
        "TestFlight 邀请接受数未知。", "",
        "## App 活动", "", *events, "",
        "同一匿名安装 ID 在每个事件内只计一次。这些计数无法推算新增安装、次日留存或实际收入。"
        "north_star_day7 表示完成第七个盖章日。", "",
        f"## YouTube 累计播放快照 · {now:%Y-%m-%d %H:%M}（上海时间）", "", *videos, "",
        "仅含已登记且频道相符的公开影片。播放量为查询时累计值，无法代表当天新增。"
        "YouTube、官网和 App 分开统计，不跨来源计算转化。", "",
    ])


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True, help="Private Markdown destination")
    parser.add_argument("--date", default="", help="Completed Shanghai day YYYY-MM-DD (default yesterday)")
    args = parser.parse_args(argv)
    try:
        day = report_day(args.date, datetime.now(timezone.utc))
    except ValueError:
        parser.error("Use YYYY-MM-DD for a completed Asia/Shanghai day")
    path = args.output
    if path.suffix.lower() != ".md":
        parser.error("Expected a Markdown destination (.md)")
    text = report(day)
    try:
        path.parent.mkdir(exist_ok=True, parents=True)
        with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent, delete=False) as dst:
            dst.write(text)
        os.replace(dst.name, path)
    except OSError:
        parser.error("Unable to write report")


if __name__ == "__main__":
    main()
