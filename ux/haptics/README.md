# Pact75 震动文件（AHAP）

这里的每个 `.ahap` 文件描述一个关键时刻的震动，格式是苹果 Core Haptics 的标准 JSON。**设计和开发共用这一份文件**：App 直接打包播放，参数不用二次翻译。

| 文件 | 时刻 | 节奏 | 无 Core Haptics 时的降级 |
|---|---|---|---|
| `select-card.ahap` | 二选一点卡片 | 单次轻点 | `UISelectionFeedbackGenerator` |
| `task-tick.ahap` | 勾选任务 / 计数达标 | 单次清脆轻点 | `UIImpactFeedbackGenerator(.light)` |
| `hold-to-seal.ahap` | 长按盖章 1.0 秒 | 低频嗡鸣逐渐增强，每 250ms 一下轻点，越来越实 | 每 250ms 一次 `.soft`，最后一次 `.medium` |
| `hold-cancel.ahap` | 长按提前松手 | 单次轻点 | `.light` |
| `pact-sealed.ahap` | 签约成功 | 一记重击 + 两下「成功」轻点 | `.heavy` + `UINotificationFeedbackGenerator.success` |
| `day-seal-drop.ahap` | 当天最后一项完成，火漆落下 | 轻点 → 约 410ms 落地重击 + 余震 → 约 560ms 成功 | `.light` → `.rigid` → `.success` |
| `wall-new-seal.ahap` | 印章墙新增一枚 | 单次中等轻点 | `.light` |
| `pause-shield.ahap` | 开启暂停盾 | 中等一下 + 轻轻一下 | `.medium` |
| `letter-seal.ahap` | 信件封口 | 折纸轻点 → 火漆落下重击 → 收尾 | `.rigid` → `.success` |
| `letter-open.ahap` | 第 75 天拆信 | 火漆两下碎裂 → 信纸掀开的轻嗡 → 成功 | `.medium` ×2 → `.success` |

时间点和 `ux/screens/3-motion-haptics/MotionSpec.png` 的动画时长对齐。动画效果见 `ux/motion/` 下的 GIF。

## 在 App 里播放（参考实现）
```swift
import CoreHaptics

final class PactHapticPlayer {
    private var engine: CHHapticEngine?

    init() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        engine = try? CHHapticEngine()
        engine?.isAutoShutdownEnabled = true
        try? engine?.start()
    }

    /// name: 不带扩展名，例如 "day-seal-drop"
    func play(_ name: String, fallback: () -> Void) {
        guard let engine,
              let url = Bundle.main.url(forResource: name, withExtension: "ahap") else { fallback(); return }
        do { try engine.start(); try engine.playPattern(from: url) } catch { fallback() }
    }
}
```

- `hold-to-seal` 需要能中途停止：用 `makeAdvancedPlayer(with:)` 加载这个文件，手指提前松开时调用 `stop(atTime:)`，然后播放 `hold-cancel`。
- 设备不支持 Core Haptics（比如 iPad）时走表格最右列的 `UIFeedbackGenerator` 降级方案。
- 遵守系统的「触感反馈」开关；两次强震动间隔至少 120ms；滚动过程中不触发。
- 开启「减弱动态效果」时**震动保留**，只降级动画。

## 怎么试手感
- 浏览器播放不了震动，**只能在真机上试**。
- 最快的方法：装 TestFlight 版本，按 `ux/motion/` 里的 GIF 操作一遍。
- 哪个时刻手感不对，就改对应 `.ahap` 里的 `Time`、`HapticIntensity`、`HapticSharpness`（都是 0–1），App 代码不用动。
