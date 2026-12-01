# Pact75 设计稿（Soft Journal UX）

这是设计画布的源文件。以后每次迭代设计，都更新这个目录，在 PR 里和代码一起 review。

- **在线画布（可交互、可评论）**：https://claude.ai/artifact/CE6hyTJpw6WWnggymuUuGo（私有，需要 owner 在 Share 里分享后才能打开）
- **这里的 `.dc.html` 是画布格式的源码**，依赖画布的运行时，**直接用浏览器打开不能正确显示**。要看效果请打开上面的在线画布，或者看 `pact75_ui_before_after.jpg`。
- `canvas/canvas.json` 记录每块画板的位置、标题和所属页面，以及画布上的便签。

## 页面与画板
| 页面 | 画板 | 内容 |
|---|---|---|
| Core screens | `Main` `Today` `Sealed` `Journey` | 签约、今日、当天完成、火漆印收集墙 |
| Onboarding quiz | `QName` `Q1Swipe` `Q2Quit` `QStart` `Q3Persona` `Q4Seal` `Q5Sign` `QNotify` `Q6Letter` `QSource` | 15 屏引导问卷（规格见 issue #3） |
| Motion & haptics | `M1Hold` `M2Drop` `M3Fly` `MotionSpec` | 长按盖章、当天落章、二选一飞卡的可交互原型，以及动效与震动规格表 |
| Tasks & pact | `T1Editor` `T2Library` `T3Types` `T4Amend` | 模板编辑器、任务库、5 种任务类型、修订契约 |
| A/B | `AToday` `BToday` `ASealed` `BSealed` | Editorial 与 Soft Girl 两种视觉方向对比（待用短视频做 A/B 测试） |

## 设计原则
- 每天的打卡流程 ≤ 10 秒：打开 → 勾选 → 盖章 →（分享）
- 加情绪，不加功能：不做宠物、宝石、轮番弹出的新手提示，Tab 不超过 3 个
- 只有一个仪式：火漆印（签约、每天盖章、收集墙）
- 前 7 天免费，引导流程里不出现付费墙
- 颜色和字体都走 `PactPalette` / `PactTypography` token，方便切换主题
