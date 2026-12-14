"""Offline tests for the private report. No HTTP service or live accounts are used."""

import io
import json
import os
import sqlite3
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from datetime import date, datetime, timezone
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import daily  # noqa: E402

DAY = date(2026, 12, 14)
START = "2026-12-13 16:00:00"
END = "2026-12-14 16:00:00"
TOKEN = "synthetic-key-never-log"
ENV = {"POSTHOG_PROJECT_ID": "123", "POSTHOG_QUERY_KEY": TOKEN, "YOUTUBE_OAUTH_JSON": TOKEN}


class Aggregate:
    def __init__(self):
        self.inputs = []

    def step(self, *args):
        self.inputs.append(args)

    def finalize(self):
        return type(self).reduce(self.inputs)


def evaluate_sql(events, sql):
    """Exercise the actual aggregation logic with SQLite equivalents of HogQL functions."""
    db = sqlite3.connect(":memory:")
    try:
        db.execute("CREATE TABLE events (timestamp, distinct_id, event, source, campaign, placement, lib)")
        db.executemany("INSERT INTO events VALUES (?,?,?,?,?,?,?)", events)
        db.create_function("toDateTime", 2, lambda stamp, zone: stamp if zone == "UTC" else None)
        funcs = {
            "countIf": lambda rows: sum(bool(ok) for ok, in rows),
            "minIf": lambda rows: min((stamp for stamp, ok in rows if ok), default=None),
            "maxIf": lambda rows: max((stamp for stamp, ok in rows if ok), default=None),
            "argMinIf": lambda rows: min(((stamp, val) for val, stamp, ok in rows if ok),
                                         default=(None, None))[1],
            "uniqExact": lambda rows: len(set(rows)),
        }
        for name, func in funcs.items():
            db.create_aggregate(name, -1, type(name, (Aggregate,), {"reduce": func}))
        return db.execute(sql.replace("properties.$lib", "lib").replace("properties.", "")).fetchall()
    finally:
        db.close()


class DailyTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.source = Path(tmp.name)
        env = patch.dict(os.environ, {}, clear=True)
        env.start()
        self.addCleanup(env.stop)
        self.config = {"enabled": True, "product": "Demo",
                       "youtube": {"handle": "@demo", "channel_id": "demo-channel"}}
        (self.source / "accounts.yaml").write_text(json.dumps(self.config))
        self.manifest("2026-12-13_example-v1", "abc12312345")

    def manifest(self, name, vid, status="published"):
        folder = self.source / "campaigns" / name
        folder.mkdir(parents=True)
        data = {"product": "Demo", "campaign_id": name,
                "publication": {"status": status, "video_id": vid, "visibility": "public"}}
        (folder / "manifest.json").write_text(json.dumps(data))

    def test_shanghai_midnight_and_manual_day(self):
        now = datetime(2026, 12, 14, 16, tzinfo=timezone.utc)
        self.assertEqual(daily.report_day("", now), DAY)
        self.assertEqual(daily.report_day("2026-12-01", now), date(2026, 12, 1))
        for wrong in ("2026-12-15", "2026-13-01", "2026-12-14'", "20261214"):
            with self.assertRaises(ValueError):
                daily.report_day(wrong, now)

    def test_real_day_query_order_dedup_and_attribution(self):
        def land(stamp, session, source="youtube", campaign="example-v1"):
            return stamp, session, "web_landing", source, campaign, None, "pact75-web-http"

        def click(stamp, session, button="hero"):
            return stamp, session, "web_testflight_click", "tiktok", "other", button, "pact75-web-http"

        later = "2026-12-14 01:00:00"
        rows = [land(START, "id01"), land(later, "id01", "direct", "profile"),
                click(later, "id01"), click(later, "id01"), click(later, "id01", "footer"),
                click(START, "early"), land(later, "early"), click(later, "early"),
                click(later, "orphan"), land(START, "at-end"), click(END, "at-end"),
                land(END, "excluded"), land("2026-12-13 15:59:59", "old"), click(later, "old"),
                land(START, "social", "instagram", "profile"),
                land(START, "unknown", "raw-private-source", "raw-private-campaign"),
                land(START, "no-campaign", "direct", None)]
        with patch.object(daily, "posthog", side_effect=lambda q: evaluate_sql(rows, q)):
            result = "\n".join(daily.web(DAY, self.source))
        self.assertIn("| youtube | example-v1 | 3 | 1 | 33.3% |", result)
        self.assertIn("| direct | none | 1 | 0 | 0.0% |", result)
        self.assertIn("| instagram | profile | 1 | 0 |", result)
        self.assertIn("| other | other | 1 | 0 |", result)
        self.assertIn("| 合计 | 全部 | 6 | 1 | 16.7% |", result)
        self.assertIn("| hero | 1 |", result)
        self.assertIn("| footer | 1 |", result)
        self.assertNotIn("raw-private", result)
        self.assertNotIn("id01", result)

    def test_app_event_install_counts(self):
        rows = [(stamp, ident, event, None, None, None, "pact75-swift-http") for stamp, ident, event in [
            (START, "anon-a", "app_launched"), (START, "anon-a", "app_launched"),
            (START, "anon-b", "app_launched"), (START, "anon-a", "day_stamped"),
            (START, "anon-b", "north_star_day7"), (START, "anon-a", "pact_signed"),
            (END, "anon-c", "day_stamped"), (START, "web-id", "purchase_succeeded")]]
        with patch.object(daily, "posthog", side_effect=lambda q: evaluate_sql(rows, q)):
            report = "\n".join(daily.app(DAY))
        for event, count in zip(daily.APP_EVENTS, [2, 1, 1, 1, 0]):
            self.assertIn(f"| {event} | {count} |", report)
        self.assertNotIn("anon-", report)

    def test_shared_project_filters_web_events_before_pairing(self):
        later = "2026-12-14 01:00:00"
        for foreign in ("other-web-http", "pact75-swift-http", None):
            with self.subTest(lib=foreign):
                rows = [
                    (START, "a", "web_landing", "youtube", "profile", None, "pact75-web-http"),
                    (later, "a", "web_testflight_click", None, None, "hero", foreign),
                    (START, "b", "web_landing", "tiktok", "profile", None, foreign),
                    (later, "b", "web_testflight_click", None, None, "footer", "pact75-web-http"),
                    (START, "c", "web_landing", "tiktok", "profile", None, foreign),
                    (later, "c", "web_landing", "youtube", "profile", None, "pact75-web-http"),
                ]
                result = evaluate_sql(rows, daily.web_query(DAY, ["profile"]))
                self.assertEqual(result, [("youtube", "profile", 2, 0, 0, 0, 0, 0)])

    def test_shared_project_filters_app_events_before_deduplication(self):
        for foreign in ("other-swift-http", "pact75-web-http", None):
            with self.subTest(lib=foreign):
                rows = [
                    (START, "anon-a", "app_launched", None, None, None, "pact75-swift-http"),
                    (START, "anon-a", "app_launched", None, None, None, foreign),
                    (START, "anon-a", "purchase_succeeded", None, None, None, foreign),
                    (START, "anon-b", "app_launched", None, None, None, foreign),
                ]
                self.assertEqual(evaluate_sql(rows, daily.app_query(DAY)), [("app_launched", 1)])

    def test_http_contract_and_incomplete_responses(self):
        os.environ.update(ENV)
        with patch.object(daily, "build_opener") as factory:
            op = factory.return_value.open
            op.return_value = io.BytesIO(b'{"results": []}')
            self.assertEqual(daily.posthog("select 1"), [])
            req = op.call_args.args[0]
            self.assertEqual(req.full_url, "https://us.posthog.com/api/projects/123/query/")
            self.assertEqual(req.get_header("Authorization"), "Bearer " + TOKEN)
            self.assertEqual(json.loads(req.data)["query"]["kind"], "HogQLQuery")
            for body in (b'{"error":"secret"}', b'{"results":[],"hasMore":true}',
                         b'{"results":[],"query_status":{"complete":false}}', b'{}', b'not json'):
                op.return_value = io.BytesIO(body)
                with self.assertRaises(ValueError):
                    daily.posthog("select 1")

    def test_unavailable_isolated_failures_and_secret_safety(self):
        os.environ.update(ENV)
        with patch.object(daily, "posthog", side_effect=[RuntimeError(TOKEN), [["day_stamped", 7]]]), \
                patch.object(daily.youtube_api, "verify_channel", side_effect=RuntimeError(TOKEN)):
            result = daily.report(DAY, self.source)
        self.assertEqual(result.count("unavailable"), 2)
        self.assertIn("| day_stamped | 7 |", result)
        self.assertNotIn("| 合计", result)
        self.assertNotIn(TOKEN, result)
        with patch.object(daily, "posthog", return_value=[["youtube", "profile", 1, 2, 0, 0, 0, 0]]), \
                patch.object(daily.youtube_api, "verify_channel", return_value={"id": "wrong"}), \
                patch.object(daily.youtube_api, "youtube_get") as get:
            result = daily.report(DAY, self.source)
        self.assertEqual(result.count("unavailable"), 3)
        get.assert_not_called()

    def test_no_config_private_output_quiet_cli(self):
        out = self.source / "private" / "report.md"
        stream = io.StringIO()
        with redirect_stdout(stream), redirect_stderr(stream), patch.object(daily, "posthog") as query:
            daily.main(["--date", "2020-01-01", "--output", str(out)])
        query.assert_not_called()
        self.assertEqual(stream.getvalue(), "")
        self.assertEqual(out.stat().st_mode & 0o077, 0)
        text = out.read_text(encoding="utf-8")
        self.assertEqual(text.count("unavailable"), 3)
        self.assertNotIn("| 0 |", text)
        self.assertIn("2020-01-01", text)
        self.assertIn("UV", text)
        self.assertIn("接受数未知", text)

    def test_automated_receipt_and_zero_landings(self):
        digest = "b" * 64
        path = self.source / "campaigns" / "2026-12-13_example-v1" / "manifest.json"
        item = json.loads(path.read_text())
        item["publication"] = {"status": "ready"}
        item["archive"] = {"sha256": digest}
        path.write_text(json.dumps(item))
        state = self.source / "state"
        receipts = state / "receipts"
        receipts.mkdir(parents=True)
        (receipts / f"{digest}.json").write_text(json.dumps({
            "product": "Demo", "channel_id": "demo-channel", "campaign_id": item["campaign_id"],
            "sha256": digest, "video_id": "abc12312345", "status": "published",
        }))
        os.environ.update(ENV, GROWTH_STATE_DIR=str(state))
        video = {"id": "abc12312345", "snippet": {"channelId": "demo-channel"},
                 "statistics": {"viewCount": "17"}, "status": {"privacyStatus": "public"}}
        with patch.object(daily, "posthog", return_value=[]), \
                patch.object(daily.youtube_api, "verify_channel", return_value={"id": "demo-channel"}), \
                patch.object(daily.youtube_api, "youtube_get", return_value={"items": [video]}):
            report = daily.report(DAY, self.source)
        self.assertIn("| 合计（1 条） | 17 |", report)
        self.assertIn("| 合计 | 全部 | 0 | 0 | — |", report)
        self.assertNotIn("unavailable", report)

    def test_youtube_current_public_channel_snapshot(self):
        self.manifest("draft", "draft000001", "draft")
        self.manifest("private", "private0001")
        self.manifest("elsewhere", "channel0001")
        self.manifest("duplicate", "abc12312345")

        def item(vid, privacy="public", channel="demo-channel"):
            return {"id": vid, "snippet": {"channelId": channel}, "statistics": {"viewCount": "42"},
                    "status": {"privacyStatus": privacy}}

        os.environ["YOUTUBE_OAUTH_JSON"] = TOKEN
        response = {"items": [item("abc12312345"), item("unexpected1"), item("private0001", "unlisted"),
                              item("channel0001", channel="different")]}
        with patch.object(daily.youtube_api, "verify_channel", return_value={"id": "demo-channel"}), \
                patch.object(daily.youtube_api, "youtube_get", return_value=response) as get:
            report = daily.report(DAY, self.source)
        self.assertEqual(get.call_args.kwargs["id"], "abc12312345,channel0001,private0001")
        self.assertIn("累计播放快照", report)
        self.assertIn("| 合计（1 条） | 42 |", report)
        self.assertNotIn("private0001", report)


if __name__ == "__main__":
    unittest.main()
