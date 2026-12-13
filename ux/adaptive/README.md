# Pact75 · 三种日常手账

这是 iPhone 交互与视觉提案。54 张主画板，另附 2 张推荐结果变体。所有路径共享同一本手账，保留 Today / Journey / Pacts 三个入口。原设计留在 [上一级](../README.md)。本目录独立运行，未改动 Swift 工程。

**本地预览**　用浏览器打开 [index.html](index.html)。从 01 点进手机会延续当前选择。左侧目录、方向键和 URL 的 #16 等数字切换到独立样例。右侧标注说明当前页面要解决的问题。手机窄屏下目录可横向滚动。GitHub 阅读器可直接看下面的图。

| 喜欢收藏片段 | 想快速看到进展 | 想专注眼前一步 |
|---|---|---|
| ![Storyteller](boards/06.jpg) | ![Finisher](boards/06-pace.jpg) | ![Quiet Starter](boards/06-still.jpg) |
| ![Keepsake](boards/16.jpg) | ![Pace](boards/17.jpg) | ![Still](boards/18.jpg) |
| ![Scrapbook](boards/32.jpg) | ![Numbers](boards/33.jpg) | ![Reflection](boards/34.jpg) |

## 建议先实现的三段

1. **签约和切换**　01 → 02–05 → 06 → 07 → 08 → 09 → 13。跳过偏好时直接走 08、09、13。首次写信在 13 可选，提醒在签约后按需开启。先让人看到第一天。
2. **当天完成**　16、17、18 共享同一份任务记录，19–24 写入明细，25 只庆祝一次。26–28 解决暂停、昨天补记和回来继续。直接打开 #16，读书加十页，再记录两杯 16 fl oz 的水，就能看到完整盖章流程。
3. **第七次回来**　29 → 32 / 33 / 34 → 36。回顾自选，跳过继续记录。37 的里程碑统计累计盖章日。51 依赖对应日期的授权状态，两者独立。

[实现交接、推荐规则、状态边界与验证计划](HANDOFF.md) · [逐页行为说明](SCREENS.md)

## 源文件

| 位置 | 内容 |
|---|---|
| [model.js](model.js) | 54 个页面的意图、选项、计票算法和初始样例 |
| [screens.js](screens.js) | 各画板的组件、文字和信息层级 |
| [studio.js](studio.js) | 点击路径、会话状态、画板导航 |
| [style.css](style.css) | 三种视觉方案、布局、交互尺寸 |
| [art](art) | 6 幅场景、16 枚贴纸和 1 枚可叠字的空白火漆印 |
| [fonts](fonts) | 原型用的字库及 OFL 许可。字符覆盖范围以字库为准 |
| [boards](boards) | 390 × 844 pt，2× JPG |

静物与风景为本项目生成的 AI 插画，火漆印由 Pact75 品牌页的几何模型导出。图标采用 Lucide，见[许可](art/lucide-LICENSE.txt)。没有复用社交媒体创作者的图片。应用实现可用 SF Symbols 对应替换。

## 复现

离线浏览本身无需安装。可选的重绘与验证依赖本机 Chrome、Node 22、Playwright 和 Sharp。在本目录运行以下命令。若已有工具环境，可直接使用对应的 NODE_PATH。

```sh
npm install --no-save --package-lock=false --prefix /tmp/pact75-design-tools playwright sharp
export NODE_PATH=/tmp/pact75-design-tools/node_modules
node verify.cjs
node render.cjs
```

原型使用会话内样例，刷新后复位。系统购买、分享、文件选择、照片选择和通知权限只展示交接点。每周数据、日期及历史记录为不同阶段的演示样本，预览不计算跨日账本。界面是英语设计稿，未在真机或 App Store 上发布。
