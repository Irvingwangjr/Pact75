# Pact75 UX 设计稿（Soft Journal）

所有设计都在这个目录里，在 GitHub 上直接打开就能看，不依赖任何外部链接。改设计时更新这里，并在 PR 里和代码一起 review。

- `screens/`：每块画板的 PNG（390×844 @2x），按页面分文件夹
- `source/`：画板源码（`.dc.html`）和 `canvas.json`（布局、页面、标题、便签），改设计就改这里
- `source/tools/render.js` + `source/support.js`：把源码重新渲染成 PNG 的脚本（见文末）

> PNG 是静态截图。动画和震动的规格见「3. 动效与震动」里的规格表，以及 issue #2、#3。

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
| 长按盖章 | 当天落章 | 二选一飞卡 |
|---|---|---|
| <img src="screens/3-motion-haptics/M1Hold.png" width="200"> | <img src="screens/3-motion-haptics/M2Drop.png" width="200"> | <img src="screens/3-motion-haptics/M3Fly.png" width="200"> |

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

## 重新渲染 PNG
改了 `source/` 下的画板之后：

```bash
cd ux/source && python3 -m http.server 8765 &
node tools/render.js "$PWD" ../screens-new   # 按 canvas.json 的 order 逐块截图
```

渲染完把新图按页面挪到 `screens/` 对应的文件夹里。`support.js` 只是一个用于截图的简化渲染器，只支持 `{{}}` 占位、`sc-for`、`sc-if`、`dc-import` 这几种语法；交互和动画不会被渲染。
