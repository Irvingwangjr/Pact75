import XCTest
@testable import Pact75

final class Pact75EngineTests: XCTestCase {

    private var nyCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/New_York")!
        return cal
    }

    // MARK: - 1.2 & 6.2 Trademark Firewall

    func testTrademarkFirewallInTemplatesAndCopy() {
        let forbidden = ["75 hard", "75 soft", "andy frisella"]

        var corpus: [String] = []
        for preset in PactPreset.all {
            corpus.append(preset.title)
            corpus.append(preset.subtitle)
            corpus.append(contentsOf: preset.commitments.map(\.title))
        }

        let sample = SamplePactData.createDay14SamplePact()
        corpus.append(sample.title)
        corpus.append(contentsOf: sample.commitments.map(\.title))
        corpus.append(contentsOf: sample.dayLogs.map(\.note))

        if let stringsURL = Bundle.main.url(forResource: "Localizable", withExtension: "strings"),
           let dict = NSDictionary(contentsOf: stringsURL) as? [String: String] {
            corpus.append(contentsOf: dict.values)
        }

        let joined = corpus.joined(separator: "\n").lowercased()
        for term in forbidden {
            XCTAssertFalse(joined.contains(term), "Trademarked term '\(term)' leaked into app templates or strings!")
        }
    }

    // MARK: - 2.1 DST & Timezone-Safe Day Numbering

    func testDeterministicDayNumberingAcrossDSTAndCalendarDays() {
        let cal = nyCalendar
        // US Spring-Forward DST occurs on 2026-03-08 (23-hour day)
        let startKey = "2026-03-06"
        let pact = Pact(title: "DST Reset", targetDays: 75, startDateKey: startKey)
        pact.commitments = [PactCommitment(title: "Walk", kind: .check, pact: pact)]

        let march06 = PactCalendarEngine.date(from: "2026-03-06", calendar: cal)!
        let march08 = PactCalendarEngine.date(from: "2026-03-08", calendar: cal)!
        let march10 = PactCalendarEngine.date(from: "2026-03-10", calendar: cal)!

        XCTAssertEqual(PactCalendarEngine.buildSnapshot(pact: pact, now: march06, calendar: cal).currentDayNumber, 1)
        XCTAssertEqual(PactCalendarEngine.buildSnapshot(pact: pact, now: march08, calendar: cal).currentDayNumber, 3)
        XCTAssertEqual(PactCalendarEngine.buildSnapshot(pact: pact, now: march10, calendar: cal).currentDayNumber, 5)
        XCTAssertEqual(PactCalendarEngine.calendarDaysBetween("2026-03-07", "2026-03-09", calendar: cal), 2)
    }

    // MARK: - 2.2 Pause Day Shield

    func testPauseDayFreezesDayNumberAndPreservesStreak() {
        let cal = nyCalendar
        let startKey = "2026-01-01"
        let pact = Pact(title: "75-Day Reset", targetDays: 75, startDateKey: startKey)
        let c1 = PactCommitment(title: "Movement", kind: .check, pact: pact)
        pact.commitments = [c1]

        // Day 1 (Jan 1) complete, Day 2 (Jan 2) complete, Jan 3 PAUSED, Jan 4 complete
        let d1 = PactDayLog(dateKey: "2026-01-01", status: .completed, progressByCommitmentID: [c1.id.uuidString: 1], pact: pact)
        let d2 = PactDayLog(dateKey: "2026-01-02", status: .completed, progressByCommitmentID: [c1.id.uuidString: 1], pact: pact)
        let d3Paused = PactDayLog(dateKey: "2026-01-03", status: .paused, progressByCommitmentID: [:], pact: pact)
        let d4 = PactDayLog(dateKey: "2026-01-04", status: .completed, progressByCommitmentID: [c1.id.uuidString: 1], pact: pact)
        pact.dayLogs = [d1, d2, d3Paused, d4]

        let jan04 = PactCalendarEngine.date(from: "2026-01-04", calendar: cal)!
        let snap = PactCalendarEngine.buildSnapshot(pact: pact, now: jan04, calendar: cal)

        // Jan 4 should be active Day 3 (not Day 4) because Jan 3 was paused!
        XCTAssertEqual(snap.currentDayNumber, 3)
        XCTAssertEqual(snap.pausedDaysCount, 1)
        // Streak must stay unbroken at 3 (Jan 1 + Jan 2 + Jan 4; pause preserves streak without breaking or inflating)
        XCTAssertEqual(snap.currentStreak, 3)
        XCTAssertEqual(snap.completedDaysCount, 3)

        // Projected end date must shift +1 day from standard 75-day span (74 + 1 = 75 calendar days after Jan 1)
        let expectedEnd = PactCalendarEngine.addingDays(75, to: startKey, calendar: cal)
        XCTAssertEqual(snap.projectedEndDateKey, expectedEnd)
    }

    // MARK: - 2.3 Yesterday Grace Backfill

    func testYesterdayBackfillUpdatesStreakAndGrid() {
        let cal = nyCalendar
        let pact = Pact(title: "30-Day Sprint", targetDays: 30, startDateKey: "2026-01-01")
        let c1 = PactCommitment(title: "Read 10 Pages", kind: .pages, targetValue: 10, stepValue: 5, pact: pact)
        pact.commitments = [c1]

        let day1 = PactDayLog(dateKey: "2026-01-01", status: .completed, progressByCommitmentID: [c1.id.uuidString: 10], pact: pact)
        pact.dayLogs = [day1]

        let jan03 = PactCalendarEngine.date(from: "2026-01-03", calendar: cal)!
        let beforeBackfill = PactCalendarEngine.buildSnapshot(pact: pact, now: jan03, calendar: cal)
        XCTAssertEqual(beforeBackfill.currentStreak, 0)
        XCTAssertEqual(beforeBackfill.cells[1].state, .missed)

        // Backfill yesterday (Jan 2)
        let yesterdayLog = PactDayLog(dateKey: beforeBackfill.yesterdayDateKey, status: .open, progressByCommitmentID: [c1.id.uuidString: 10], pact: pact)
        PactCalendarEngine.syncStatus(for: yesterdayLog, commitments: pact.sortedCommitments)
        pact.dayLogs.append(yesterdayLog)

        let afterBackfill = PactCalendarEngine.buildSnapshot(pact: pact, now: jan03, calendar: cal)
        XCTAssertEqual(afterBackfill.currentStreak, 2)
        XCTAssertEqual(afterBackfill.completedDaysCount, 2)
        XCTAssertEqual(afterBackfill.cells[1].state, .completed)
    }

    // MARK: - 2.4 North Star Metric & Widget Snapshot Codable

    func testNorthStarMetricAndWidgetSnapshotSerialization() throws {
        let cal = nyCalendar
        let sample = SamplePactData.createDay14SamplePact(
            now: PactCalendarEngine.date(from: "2026-01-20", calendar: cal)!,
            calendar: cal
        )
        let snap = PactCalendarEngine.buildSnapshot(
            pact: sample,
            now: PactCalendarEngine.date(from: "2026-01-20", calendar: cal)!,
            calendar: cal
        )
        XCTAssertEqual(snap.currentDayNumber, 14)
        XCTAssertEqual(snap.completedDaysCount, 13)
        XCTAssertEqual(snap.pausedDaysCount, 1)
        XCTAssertTrue(snap.northStarAchieved)

        let widget = PactCalendarEngine.makeWidgetSnapshot(
            pact: sample,
            now: PactCalendarEngine.date(from: "2026-01-20", calendar: cal)!,
            calendar: cal
        )
        let encoded = try JSONEncoder().encode(widget)
        let decoded = try JSONDecoder().decode(PactWidgetSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, widget)
        XCTAssertEqual(decoded.dayNumber, 14)
        XCTAssertEqual(decoded.completedToday, 3)
        XCTAssertEqual(decoded.totalToday, 5)
    }

    // MARK: - 3.1 Hydration oz/mL & Reading Stepper Math

    func testHydrationAndReadingProgressCompletion() {
        let water = PactCommitment(title: "Hydration", kind: .water, targetValue: 64, stepValue: 8)
        let reading = PactCommitment(title: "Read 10 Pages", kind: .pages, targetValue: 10, stepValue: 5)

        XCTAssertEqual(WaterUnit.oz.formatAmount(fromOz: 64), "64 oz")
        let mlStr = WaterUnit.ml.formatAmount(fromOz: 64)
        XCTAssertTrue(mlStr.hasSuffix(" mL"))

        // 8 taps of +8 oz completes 64 oz
        XCTAssertFalse(PactCalendarEngine.isCommitmentComplete(water, progress: 56))
        XCTAssertTrue(PactCalendarEngine.isCommitmentComplete(water, progress: 64))

        // Converting +250 mL back to oz accumulates cleanly
        let eightMetricPoursOz = WaterUnit.ml.ozValue(fromDisplay: 250) * 8
        XCTAssertTrue(PactCalendarEngine.isCommitmentComplete(water, progress: eightMetricPoursOz))

        // Reading 2 taps of +5 pages completes 10 pages
        XCTAssertFalse(PactCalendarEngine.isCommitmentComplete(reading, progress: 5))
        XCTAssertTrue(PactCalendarEngine.isCommitmentComplete(reading, progress: 10))
    }

    // MARK: - 3.4 Free Day 7 Cap & Day 1–7 Read Access

    func testFreeDaySevenGatePreservesHistoryAndGatesDayEight() {
        let cal = nyCalendar
        let pact = Pact(title: "75-Day Reset", targetDays: 75, startDateKey: "2026-01-01")
        pact.commitments = [PactCommitment(title: "Walk", kind: .check, pact: pact)]

        let jan07 = PactCalendarEngine.date(from: "2026-01-07", calendar: cal)!
        let snapDay7 = PactCalendarEngine.buildSnapshot(pact: pact, now: jan07, calendar: cal)
        XCTAssertEqual(snapDay7.currentDayNumber, 7)
        XCTAssertFalse(snapDay7.requiresProToLog(dateKey: "2026-01-07", isPro: false))

        let jan08 = PactCalendarEngine.date(from: "2026-01-08", calendar: cal)!
        let snapDay8 = PactCalendarEngine.buildSnapshot(pact: pact, now: jan08, calendar: cal)
        XCTAssertEqual(snapDay8.currentDayNumber, 8)
        // Day 1–7 remain accessible on Free; Day 8 requires Pro
        XCTAssertFalse(snapDay8.requiresProToLog(dateKey: "2026-01-07", isPro: false))
        XCTAssertTrue(snapDay8.requiresProToLog(dateKey: "2026-01-08", isPro: false))
        // Pro unlocks Day 8+
        XCTAssertFalse(snapDay8.requiresProToLog(dateKey: "2026-01-08", isPro: true))
    }

    // MARK: - 5.4 CSV Export Integrity

    func testCSVExporterHeaderAndRows() throws {
        let cal = nyCalendar
        let now = PactCalendarEngine.date(from: "2026-01-20", calendar: cal)!
        let sample = SamplePactData.createDay14SamplePact(now: now, calendar: cal)
        let url = try XCTUnwrap(PactCSVExporter.exportURL(pact: sample, now: now, calendar: cal))
        let csv = try String(contentsOf: url, encoding: .utf8)
        let lines = csv.split(separator: "\n")

        XCTAssertEqual(lines.first, "Date,DayNumber,Status,CompletedTasks,TotalTasks,Note")
        XCTAssertEqual(lines.count, 16) // 1 header + 15 day logs (14 prior + today)
        XCTAssertTrue(csv.contains("\"paused\""))
        XCTAssertTrue(csv.contains("\"completed\""))
    }

    // MARK: - Telemetry Privacy & QA Suppression

    func testTelemetryPayloadPrivacyAndQASuppression() {
        XCTAssertTrue(PactTelemetry.isSuppressedForTesting)
        let payload = PactTelemetry.buildPayload(
            event: "north_star_day7",
            properties: ["target_days": 75],
            distinctID: "anon-test-id",
            apiKey: "phc_test"
        )
        XCTAssertEqual(payload["event"] as? String, "north_star_day7")
        XCTAssertEqual(payload["distinct_id"] as? String, "anon-test-id")
        let props = payload["properties"] as? [String: Any]
        XCTAssertEqual(props?["$process_person_profile"] as? Bool, false)
        XCTAssertEqual(props?["target_days"] as? Int, 75)
    }
}
