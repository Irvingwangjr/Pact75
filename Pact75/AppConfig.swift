import Foundation

enum AppConfig {
    static let freeItemLimit = 7

    // Live GitHub Pages URLs (served from /docs on main branch)
    static let privacyPolicyURL = URL(string: "https://irvingwangjr.github.io/Pact75/privacy.html")!
    static let termsOfServiceURL = URL(string: "https://irvingwangjr.github.io/Pact75/terms.html")!
    static let supportURL = URL(string: "https://irvingwangjr.github.io/Pact75/")!
    static let supportEmail = "kiinkrft@gmail.com"

    enum ProductID {
        static let proMonthly = "com.irvingwangjr.pact75.pro.monthly"
        static let proYearly = "com.irvingwangjr.pact75.pro.yearly"
        static let proLifetime = "com.irvingwangjr.pact75.pro.lifetime"
        static let all: [String] = [proMonthly, proYearly, proLifetime]
    }

    enum Telemetry {
        static let postHogHost = "https://us.i.posthog.com"
        static let postHogAPIKey = "phc_wuxeoVZSA3twTB3ddU3UYkeCtrNi8eLyspp3ybBCTduc"
    }
}
