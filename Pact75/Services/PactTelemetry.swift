import Foundation

/// Zero-SDK, privacy-first anonymous funnel telemetry backed by PostHog HTTP capture API.
/// - Zero third-party SPM dependencies, zero IDFA, zero cross-app tracking, zero PII.
/// - Automatically suppressed during XCTest / QA simulator runs so tests never pollute funnels.
enum PactTelemetry {
    private static let installIDKey = "pact75.telemetry.anonymousInstallID"
    private static let northStarLoggedPrefix = "pact75.telemetry.northStarDay7."

    static var isSuppressedForTesting: Bool {
        let env = ProcessInfo.processInfo.environment
        if env["XCTestConfigurationFilePath"] != nil { return true }
        let args = ProcessInfo.processInfo.arguments
        return args.contains("-qaResetState") || args.contains("-qaSeedSample")
    }

    static var anonymousInstallID: String {
        let defaults = UserDefaults.standard
        if let existing = defaults.string(forKey: installIDKey), !existing.isEmpty {
            return existing
        }
        let generated = "anon-\(UUID().uuidString.lowercased())"
        defaults.set(generated, forKey: installIDKey)
        return generated
    }

    /// Pure payload builder (unit-tested for zero PII & anonymous-only PostHog personless mode).
    static func buildPayload(
        event: String,
        properties: [String: Any] = [:],
        distinctID: String = anonymousInstallID,
        apiKey: String = AppConfig.Telemetry.postHogAPIKey
    ) -> [String: Any] {
        var props = properties
        props["$process_person_profile"] = false
        props["$lib"] = "pact75-swift-http"
        props["app_version"] = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        props["locale"] = Locale.current.identifier
        return [
            "api_key": apiKey,
            "event": event,
            "distinct_id": distinctID,
            "properties": props
        ]
    }

    static func track(_ event: String, properties: [String: Any] = [:]) {
        guard !isSuppressedForTesting else { return }
        let key = AppConfig.Telemetry.postHogAPIKey
        guard !key.isEmpty, let url = URL(string: "\(AppConfig.Telemetry.postHogHost)/i/v0/e/") else {
            return
        }

        let payload = buildPayload(event: event, properties: properties, apiKey: key)
        guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.httpBody = body
        req.timeoutInterval = 8
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        URLSession.shared.dataTask(with: req) { _, _, _ in }.resume()
    }

    /// Fires our North Star metric (`north_star_day7`) at most once per real pact when 7 full days are stamped.
    static func trackNorthStarDay7IfFirstTime(pactID: UUID, targetDays: Int) {
        let key = "\(northStarLoggedPrefix)\(pactID.uuidString)"
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: key) else { return }
        defaults.set(true, forKey: key)
        track("north_star_day7", properties: ["target_days": targetDays])
    }
}
