import Foundation
import SwiftData

/// Deterministic Day-14 Sample Pact for App Review 2.1, Simulator Visual QA, and real-device video capture.
enum SamplePactData {
    // Relative dates keep the sample interactive. With June 14 as today this is the design ledger.
    static func createDay14SamplePact(now: Date = Date(), calendar: Calendar = .current) -> Pact {
        let today = PactCalendarEngine.dateKey(from: now, calendar: calendar)
        let start = PactCalendarEngine.addingDays(-13, to: today, calendar: calendar)
        func date(_ day: Int) -> String { PactCalendarEngine.addingDays(day - 1, to: start, calendar: calendar) }
        let pact = Pact(title: String(localized: "sample.pact.title"), targetDays: 75,
                        startDateKey: start, isActive: true, isSample: true,
                        sealColorHex: PactSealColor.rose.rawValue,
                        letterToDay75: String(localized: "sample.pact.letter"), letterOpenDateKey: date(75))
        let walk = PactCommitment(title: String(localized: "quick.default.walk"), kind: .minutes,
                                  targetValue: 15, stepValue: 5, symbolName: "figure.walk", sortOrder: 0, pact: pact)
        let book = PactCommitment(title: String(localized: "quick.default.read"), kind: .pages,
                                  targetValue: 10, stepValue: 5, symbolName: "book.closed.fill", sortOrder: 1, pact: pact)
        let water = PactCommitment(title: String(localized: "quick.default.water"), kind: .water,
                                   targetValue: 64, stepValue: 8, symbolName: "drop.fill", sortOrder: 2, pact: pact)
        pact.commitments = [walk, book, water]
        var edit = PactAmendmentRecord(amendmentNumber: 1, effectiveDateKey: date(9),
            effectiveDayNumber: 9, reason: "", summary: walk.title,
            createdAt: PactCalendarEngine.date(from: date(8), calendar: calendar) ?? now)
        edit.previousGoals = pact.sortedCommitments.map {
            PactCommitmentDraft(id: $0.id, title: $0.title, kind: $0.kind,
                targetValue: $0.id == walk.id ? 20 : $0.targetValue, stepValue: $0.stepValue,
                symbolName: $0.symbolName)
        }
        pact.amendments = [edit]
        pact.lastAmendedDateKey = date(8)
        let pages: [Double] = [10, 12, 10, 10, 10, 14, 10, 10, 10, 10, 10, 10, 10, 4]
        pact.dayLogs = (1...14).map { day in
            let amounts: [String: Double] = [
                walk.id.uuidString: day <= 8 ? 20 : 15,
                book.id.uuidString: pages[day - 1],
                water.id.uuidString: day == 14 ? 32 : 64
            ]
            return PactDayLog(dateKey: date(day), status: day == 14 ? .open : .completed,
                              progressByCommitmentID: amounts,
                              note: day == 7 ? String(localized: "sample.note.day1") : "", pact: pact)
        }
        return pact
    }
}
