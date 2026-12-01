import Foundation
import SwiftData

/// Deterministic Day-14 Sample Pact for App Review 2.1, Simulator Visual QA, and real-device video capture.
enum SamplePactData {
    static func createDay14SamplePact(now: Date = Date(), calendar: Calendar = .current) -> Pact {
        let todayKey = PactCalendarEngine.dateKey(from: now, calendar: calendar)
        // 13 completed days + 1 paused day = 14 calendar days elapsed before today -> today is Day 14!
        let startKey = PactCalendarEngine.addingDays(-14, to: todayKey, calendar: calendar)

        let pact = Pact(
            title: "Soft Reset",
            targetDays: 75,
            startDateKey: startKey,
            isActive: true,
            isSample: true,
            displayName: "Mia",
            persona: PactPersona.softRomantic.rawValue,
            sealColorHex: PactSealColor.rose.rawValue,
            sealEmblem: PactSealEmblem.initial.rawValue,
            whyNote: String(localized: "today.defaultWhyQuote"),
            letterToDay75: "I hope you finally believe you can keep a promise to yourself. I hope the mornings got softer. Whatever happened — I'm proud you started.",
            letterOpenDateKey: PactCalendarEngine.addingDays(75, to: startKey, calendar: calendar)
        )

        let c1 = PactCommitment(title: "45 min Movement", kind: .check, targetValue: 1, stepValue: 1, symbolName: "figure.walk", sortOrder: 0, pact: pact)
        let c2 = PactCommitment(title: "Hydration Goal", kind: .water, targetValue: 64, stepValue: 8, symbolName: "drop.fill", sortOrder: 1, pact: pact)
        let c3 = PactCommitment(title: "Read 10 Pages", kind: .pages, targetValue: 10, stepValue: 5, symbolName: "book.closed.fill", sortOrder: 2, pact: pact)
        let c4 = PactCommitment(title: "30 min Fresh Air", kind: .minutes, targetValue: 30, stepValue: 15, symbolName: "sun.max.fill", sortOrder: 3, pact: pact)
        let c5 = PactCommitment(title: "Evening Reflection", kind: .check, targetValue: 1, stepValue: 1, symbolName: "pencil.and.outline", sortOrder: 4, pact: pact)
        pact.commitments = [c1, c2, c3, c4, c5]

        let sampleNotes: [Int: String] = [
            0: "Day 1 signed. Starting steady and keeping evenings screen-free.",
            3: "Hit hydration target before 6 PM for the first time.",
            7: "Used a Pause Day shield while recovering from a mild cold.",
            12: "Two weeks in — reading 10 pages before bed feels automatic now."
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
