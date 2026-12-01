import Foundation
import SwiftData

/// Deterministic Day-14 Sample Pact for App Review 2.1, Simulator Visual QA, and real-device video capture.
enum SamplePactData {
    static func createDay14SamplePact(now: Date = Date(), calendar: Calendar = .current) -> Pact {
        let todayKey = PactCalendarEngine.dateKey(from: now, calendar: calendar)
        // 13 completed days + 1 paused day = 14 calendar days elapsed before today -> today is Day 14!
        let startKey = PactCalendarEngine.addingDays(-14, to: todayKey, calendar: calendar)

        let pact = Pact(
            title: String(localized: "sample.pact.title"),
            targetDays: 75,
            startDateKey: startKey,
            isActive: true,
            isSample: true,
            displayName: String(localized: "onboarding.name.defaultPreview"),
            persona: PactPersona.softRomantic.rawValue,
            sealColorHex: PactSealColor.rose.rawValue,
            sealEmblem: PactSealEmblem.initial.rawValue,
            whyNote: String(localized: "today.defaultWhyQuote"),
            letterToDay75: String(localized: "sample.pact.letter"),
            letterOpenDateKey: PactCalendarEngine.addingDays(75, to: startKey, calendar: calendar)
        )

        let c1 = PactCommitment(title: String(localized: "sample.task.movement"), kind: .check, targetValue: 1, stepValue: 1, symbolName: "figure.walk", sortOrder: 0, pact: pact)
        let c2 = PactCommitment(title: String(localized: "sample.task.water"), kind: .water, targetValue: 64, stepValue: 8, symbolName: "drop.fill", sortOrder: 1, pact: pact)
        let c3 = PactCommitment(title: String(localized: "sample.task.read"), kind: .pages, targetValue: 10, stepValue: 5, symbolName: "book.closed.fill", sortOrder: 2, pact: pact)
        let c4 = PactCommitment(title: String(localized: "sample.task.freshAir"), kind: .minutes, targetValue: 30, stepValue: 15, symbolName: "sun.max.fill", sortOrder: 3, pact: pact)
        let c5 = PactCommitment(title: String(localized: "sample.task.reflection"), kind: .check, targetValue: 1, stepValue: 1, symbolName: "pencil.and.outline", sortOrder: 4, pact: pact)
        pact.commitments = [c1, c2, c3, c4, c5]

        let sampleNotes: [Int: String] = [
            0: String(localized: "sample.note.day1"),
            3: String(localized: "sample.note.day4"),
            7: String(localized: "sample.note.day8"),
            12: String(localized: "sample.note.day13")
        ]

        var logs: [PactDayLog] = []
        for offset in 0..<14 {
            let dk = PactCalendarEngine.addingDays(offset, to: startKey, calendar: calendar)
            if offset == 7 {
                let paused = PactDayLog(
                    dateKey: dk,
                    status: .paused,
                    progressByCommitmentID: [:],
                    note: sampleNotes[offset] ?? "",
                    pact: pact
                )
                logs.append(paused)
            } else {
                let fullProgress: [String: Double] = [
                    c1.id.uuidString: 1,
                    c2.id.uuidString: 64,
                    c3.id.uuidString: 10,
                    c4.id.uuidString: 30,
                    c5.id.uuidString: 1
                ]
                logs.append(
                    PactDayLog(
                        dateKey: dk,
                        status: .completed,
                        progressByCommitmentID: fullProgress,
                        note: sampleNotes[offset] ?? "",
                        pact: pact
                    )
                )
            }
        }

        // Today (Day 14): 3 of 5 completed so tapping the final 2 triggers the live Wax Seal celebration!
        let todayPartial: [String: Double] = [
            c1.id.uuidString: 1,
            c2.id.uuidString: 48,
            c3.id.uuidString: 10,
            c4.id.uuidString: 30,
            c5.id.uuidString: 0
        ]
        logs.append(
            PactDayLog(
                dateKey: todayKey,
                status: .open,
                progressByCommitmentID: todayPartial,
                note: "",
                pact: pact
            )
        )

        pact.dayLogs = logs
        return pact
    }
}
