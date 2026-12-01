import Foundation
import CoreHaptics
import QuartzCore
import UIKit
import os

/// All 10 Core Haptics AHAP cues shared 1:1 with `ux/haptics/*.ahap`.
enum PactHapticCue: String, CaseIterable, Identifiable {
    case selectCard = "select-card"
    case taskTick = "task-tick"
    case holdToSeal = "hold-to-seal"
    case holdCancel = "hold-cancel"
    case pactSealed = "pact-sealed"
    case daySealDrop = "day-seal-drop"
    case wallNewSeal = "wall-new-seal"
    case pauseShield = "pause-shield"
    case letterSeal = "letter-seal"
    case letterOpen = "letter-open"

    var id: String { rawValue }

    var isHeavy: Bool {
        switch self {
        case .pactSealed, .daySealDrop, .letterSeal, .letterOpen:
            return true
        case .selectCard, .taskTick, .holdToSeal, .holdCancel, .wallNewSeal, .pauseShield:
            return false
        }
    }

    func bundleURL(in bundle: Bundle = .main) -> URL? {
        bundle.url(forResource: rawValue, withExtension: "ahap")
            ?? bundle.url(forResource: rawValue, withExtension: "ahap", subdirectory: "Haptics")
    }
}

/// Core Haptics AHAP playback engine with `@MainActor` isolation, monotonic generation guard against stale
/// background shutdown callbacks, foreground recovery, monotonic `CACurrentMediaTime()` 120ms heavy-cooldown guard,
/// interruptible `makeAdvancedPlayer` for 1.0s hold-to-seal, and `UIFeedbackGenerator` fallback.
@MainActor
final class PactHapticPlayer {
    static let shared = PactHapticPlayer()

    private var engine: CHHapticEngine?
    private var holdPlayer: CHHapticAdvancedPatternPlayer?
    private var lastHeavyTimestamp: CFTimeInterval = -Double.greatestFiniteMagnitude
    private let minimumHeavyInterval: CFTimeInterval = 0.12
    private var engineNeedsStart = true

    /// Thread-safe monotonic epoch incremented on every `engine.start()` / `startHoldToSeal()`
    /// so an earlier background `stoppedHandler` / `resetHandler` callback can never clobber a newer `holdPlayer`.
    private let generationLock = OSAllocatedUnfairLock<UInt64>(initialState: 0)

    private let supportsCoreHaptics: Bool

    init() {
        self.supportsCoreHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
        setupEngineIfSupported()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    private func bumpGeneration() -> UInt64 {
        generationLock.withLock { gen in
            gen &+= 1
            return gen
        }
    }

    private func currentGeneration() -> UInt64 {
        generationLock.withLock { $0 }
    }

    private func setupEngineIfSupported() {
        guard supportsCoreHaptics else { return }
        do {
            let eng = try CHHapticEngine()
            eng.isAutoShutdownEnabled = true
            let lock = generationLock

            eng.stoppedHandler = { [weak self] _ in
                let observedGen = lock.withLock { $0 }
                Task { @MainActor [weak self] in
                    guard let self, self.currentGeneration() == observedGen else { return }
                    self.engineNeedsStart = true
                    self.holdPlayer = nil
                }
            }
            eng.resetHandler = { [weak self] in
                let observedGen = lock.withLock { $0 }
                Task { @MainActor [weak self] in
                    guard let self, self.currentGeneration() == observedGen else { return }
                    self.engineNeedsStart = true
                    self.holdPlayer = nil
                    self.restartEngineIfNeeded()
                }
            }
            self.engine = eng
            _ = bumpGeneration()
            try eng.start()
            self.engineNeedsStart = false
        } catch {
            self.engine = nil
        }
    }

    @objc private func handleWillEnterForeground() {
        restartEngineIfNeeded()
    }

    func prepare() {
        restartEngineIfNeeded()
    }

    private func restartEngineIfNeeded() {
        guard supportsCoreHaptics else { return }
        if engine == nil {
            setupEngineIfSupported()
            return
        }
        guard engineNeedsStart else { return }
        do {
            _ = bumpGeneration()
            try engine?.start()
            engineNeedsStart = false
        } catch {
            engineNeedsStart = true
        }
    }

    private func allowPlay(for cue: PactHapticCue) -> Bool {
        guard cue.isHeavy else { return true }
        let now = CACurrentMediaTime()
        guard now - lastHeavyTimestamp >= minimumHeavyInterval else { return false }
        lastHeavyTimestamp = now
        return true
    }

    /// Plays an AHAP cue; falls back to `fallback()` when Core Haptics is unavailable, file is missing, or playback errors.
    func play(_ cue: PactHapticCue, fallback: () -> Void) {
        guard allowPlay(for: cue) else { return }

        guard supportsCoreHaptics,
              let url = cue.bundleURL() else {
            fallback()
            return
        }

        if engine == nil {
            setupEngineIfSupported()
        }
        guard let engine else {
            fallback()
            return
        }

        do {
            _ = bumpGeneration()
            try engine.start()
            engineNeedsStart = false
            try engine.playPattern(from: url)
        } catch {
            engineNeedsStart = true
            fallback()
        }
    }

    /// Starts the interruptible 1.0s `hold-to-seal.ahap` via `CHHapticAdvancedPatternPlayer`.
    /// Returns `true` when Core Haptics is driving the hold pattern; `false` means caller should drive timed fallback ticks.
    @discardableResult
    func startHoldToSeal() -> Bool {
        stopHoldPlayer()

        guard supportsCoreHaptics,
              let url = PactHapticCue.holdToSeal.bundleURL() else {
            return false
        }

        if engine == nil {
            setupEngineIfSupported()
        }
        guard let engine else { return false }

        do {
            _ = bumpGeneration()
            try engine.start()
            engineNeedsStart = false
            let pattern = try CHHapticPattern(contentsOf: url)
            let player = try engine.makeAdvancedPlayer(with: pattern)
            holdPlayer = player
            try player.start(atTime: CHHapticTimeImmediate)
            return true
        } catch {
            holdPlayer = nil
            engineNeedsStart = true
            return false
        }
    }

    /// Immediately stops an in-progress `hold-to-seal` pattern (finger lifted early, drag cancelled, or view disappeared).
    func stopHoldPlayer() {
        guard let player = holdPlayer else { return }
        holdPlayer = nil
        try? player.stop(atTime: CHHapticTimeImmediate)
    }
}
