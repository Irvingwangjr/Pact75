# Pact75 · iPhone UI/UX

**[新版设计与交互原型 · 54 张画板](adaptive/README.md)**　[逐页查看](adaptive/SCREENS.md) · [实现交接](adaptive/HANDOFF.md)

![Keepsake · Set up, record, seal](adaptive/styles.jpg)

---

# 上一版 · Soft Journal

所有设计都在这个目录里，在 GitHub 上直接打开就能看，不依赖任何外部链接。改设计时更新这里，并在 PR 里和代码一起 review。

| 目录 | 内容 | 怎么看 |
|---|---|---|
| `screens/` | 每块画板的 PNG（390×844 @2x），按页面分文件夹 | GitHub 上直接看，下文已内嵌 |
| `motion/` | 关键交互的 GIF 录屏 | GitHub 上直接看，见「3. 动效与震动」 |
| `source/` | 可交互的 HTML 原型源码 + `canvas.json` | 本地运行，见「可交互原型」 |
| `haptics/` | 每个关键时刻的震动文件（苹果 AHAP 格式） | 真机播放，见 `haptics/README.md` |

![改版前后对比](screens/0-before-after.jpg)

## 设计原则
- 每天的打卡流程 ≤ 10 秒：打开 → 勾选 → 盖章 →（分享）
- 加情绪，不加功能：不做宠物、宝石、轮番弹出的新手提示，Tab 不超过 3 个
- 只有一个仪式：火漆印（签约、每天盖章、收集墙）
- 前 7 天免费，引导流程里不出现付费墙
- 颜色和字体都走 `PactPalette` / `PactTypography` token，方便切换主题

## 1. 核心页面
| 签约 | 今日 | 当天完成 | 火漆印收集墙 |
|---|---|---|---|
| <img src="screens/1-core/Main.png" width="200"> | <img src="screens/1-core/Today.png" width="200"> | <img src="screens/1-core/Sealed.png" width="200"> | <img src="screens/1-core/Journey.png" width="200"> |

## 2. 引导问卷（15 屏，70–90 秒）
流程：名字 → 二选一 ×6 → 以前为什么放弃 → 开始时间和强度 → 人格卡 → 挑火漆印 → 签名盖章 → 提醒说明 → 写给第 75 天的信（可跳过）→ 从哪里知道我们（可跳过）

| 名字 | 二选一 | 为什么放弃 | 开始时间和强度 | 人格卡 |
|---|---|---|---|---|
| <img src="screens/2-onboarding-quiz/QName.png" width="160"> | <img src="screens/2-onboarding-quiz/Q1Swipe.png" width="160"> | <img src="screens/2-onboarding-quiz/Q2Quit.png" width="160"> | <img src="screens/2-onboarding-quiz/QStart.png" width="160"> | <img src="screens/2-onboarding-quiz/Q3Persona.png" width="160"> |

| 挑火漆印 | 签名盖章 | 提醒说明 | 写给第 75 天的信 | 从哪里知道我们 |
|---|---|---|---|---|
| <img src="screens/2-onboarding-quiz/Q4Seal.png" width="160"> | <img src="screens/2-onboarding-quiz/Q5Sign.png" width="160"> | <img src="screens/2-onboarding-quiz/QNotify.png" width="160"> | <img src="screens/2-onboarding-quiz/Q6Letter.png" width="160"> | <img src="screens/2-onboarding-quiz/QSource.png" width="160"> |

规则：每个答案都要改变点什么（任务、语气、火漆、提醒、日期）；不问身体数据；不做假进度条；引导中不请求评分；不出现无来源的统计数字。

## 3. 动效与震动
右上角的小标签显示**此刻应该触发的震动类型**（浏览器本身没法震动）。对应的震动文件见 `haptics/`。

| 长按盖章（先提前松手取消，再按满 1 秒） | 当天最后一项完成 → 火漆落下 | 二选一飞卡 |
|---|---|---|
| <img src="motion/M1Hold.gif" width="230"> | <img src="motion/M2Drop.gif" width="230"> | <img src="motion/M3Fly.gif" width="230"> |
| `hold-to-seal.ahap` → `hold-cancel.ahap` / `pact-sealed.ahap` | `task-tick.ahap` → `day-seal-drop.ahap` | `select-card.ahap` |

| 挑火漆印（实时预览） | 5 种任务类型 |
|---|---|
| <img src="motion/Q4Seal.gif" width="230"> | <img src="motion/T3Types.gif" width="230"> |

<img src="screens/3-motion-haptics/MotionSpec.png" width="820">

## 4. 任务模型
任务库（约 25 个任务，分 Move / Nourish / Mind / Glow / Digital 5 类）→ 模板（Soft / Medium / Hard / Glow Up / Mental Reset）→ 微调（最多 6 项）→ 签约 → 修订（v1.1）

| 模板编辑器 | 任务库 | 5 种任务类型 | 修订契约（v1.1） |
|---|---|---|---|
| <img src="screens/4-tasks-pact/T1Editor.png" width="200"> | <img src="screens/4-tasks-pact/T2Library.png" width="200"> | <img src="screens/4-tasks-pact/T3Types.png" width="200"> | <img src="screens/4-tasks-pact/T4Amend.png" width="200"> |

## 5. A/B 测试：Editorial vs Soft Girl（待用短视频测试）
| A · 今日 | B · 今日 | A · 当天完成 | B · 当天完成 |
|---|---|---|---|
| <img src="screens/5-ab-editorial-vs-softgirl/AToday.png" width="200"> | <img src="screens/5-ab-editorial-vs-softgirl/BToday.png" width="200"> | <img src="screens/5-ab-editorial-vs-softgirl/ASealed.png" width="200"> | <img src="screens/5-ab-editorial-vs-softgirl/BSealed.png" width="200"> |

B 版的变化：粉色到蜜桃色的渐变、手写体点缀、闺蜜语气文案（emoji 只用在文案里，不当图标）、贴纸、盖章时的花瓣效果、生活方式照片位。

## 可交互原型
```bash
cd ux/source && python3 -m http.server 8765
# 浏览器打开 http://127.0.0.1:8765/ ，首页列出所有画板，标了 interactive 的可以点
```
大多数画板直接双击 `.dc.html` 也能打开；`AToday`、`ASealed` 引用了其他画板，必须用本地服务器打开。`support.js` 是一个轻量运行时：支持 `{{}}` 占位、`sc-for`、`sc-if`、`dc-import`、点击 / 按下 / 松开事件和 `setState` 重新渲染。

## 改设计后重新生成 PNG
```bash
cd ux/source && python3 -m http.server 8765 &
node tools/render.js "$PWD" ../screens-new   # 按 canvas.json 的 order 逐块截图
```
渲染完把新图按页面挪到 `screens/` 对应的文件夹里。GIF 用 Playwright 录屏后再用 ffmpeg 转换。
