import SwiftUI
import SwiftData

@main
struct Pact75App: App {
    @State private var store = StoreManager()
    private let sharedModelContainer: ModelContainer

    init() {
        let args = ProcessInfo.processInfo.arguments
        let isQAInMemory = args.contains("-qaResetState") || args.contains("-qaSeedSample")

        if isQAInMemory {
            PactPhotoStore.activateQAStorage()
        }

        if args.contains("-qaResetState") {
            UserDefaults.standard.set(false, forKey: "hasCompletedPactOnboarding")
            UserDefaults.standard.set(WaterUnit.oz.rawValue, forKey: "waterUnit")
            UserDefaults.standard.set(PactVisualTheme.editorial.rawValue, forKey: "pactVisualTheme")
            UserDefaults.standard.set(0, forKey: "journalCover")
            UserDefaults.standard.set(false, forKey: "dailyReminderEnabled")
        } else if args.contains("-qaSeedSample") && args.contains("-qaScreen") {
            UserDefaults.standard.set(0, forKey: "journalCover")
        } else if UserDefaults.standard.object(forKey: "waterUnit") == nil {
            let defaultUnit: WaterUnit = Locale.current.measurementSystem == .us ? .oz : .ml
            UserDefaults.standard.set(defaultUnit.rawValue, forKey: "waterUnit")
        }

        let schema = Schema([
            Pact.self,
            PactCommitment.self,
            PactDayLog.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: isQAInMemory)
        do {
            sharedModelContainer = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not initialize Pact75 ModelContainer: \(error)")
        }
        PactTelemetry.track("app_launched")
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
        .modelContainer(sharedModelContainer)
    }
}
