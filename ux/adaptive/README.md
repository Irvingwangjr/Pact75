# Pact75 · Keepsake

[打开交互稿](index.html) · [54 张画板](SCREENS.md) · [交接说明](HANDOFF.md) · [全景长图](overview.jpg) · [原生模拟器截图](native.jpg)

![开始、今天和盖章](styles.jpg)

主线是 01 → 08 选时长 → 09 编辑承诺 → 13 签约 → 16 今日。可选问卷只推荐习惯组合。封面可以更换，记录、周报和付费页都使用同一套纸张与印章。

在浏览器打开本地 index.html，左右方向键切换画板。侧栏载入独立场景，手机内点击则保留会话选择。界面按 390 × 844 pt 设计，画板以 2× 分辨率导出。

native.jpg 是 iPhone SE 模拟器的独立场景截图。签约和首日按当前日期演示，Today 与 Journey 使用第 14 天样本，完成动画由 QA 入口触发。

静物与风景为本项目生成的 AI 插画，火漆印由 Pact75 品牌页的几何模型导出。图标采用 Lucide，见[许可](art/lucide-LICENSE.txt)。没有复用社交媒体创作者的图片。应用实现可用 SF Symbols 对应替换。

## 复现

离线浏览本身无需安装。可选的重绘与验证依赖本机 Chrome、Node 22、Playwright 和 Sharp。在本目录运行以下命令。若已有工具环境，可直接使用对应的 NODE_PATH。

```sh
npm install --no-save --package-lock=false --prefix /tmp/pact75-design-tools playwright sharp
export NODE_PATH=/tmp/pact75-design-tools/node_modules
node verify.cjs
node render.cjs
node overview.cjs
```

原型使用会话内样例，刷新后复位。系统购买、分享、文件选择、照片选择和通知权限只展示交接点。日期取自交接说明中的固定演示时间线，原型不会自动跨日。界面是英语设计稿，未在真机或 App Store 上发布。
