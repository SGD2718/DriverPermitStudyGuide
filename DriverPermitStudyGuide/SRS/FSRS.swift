
// SRS/FSRS.swift
import Foundation

/// Free Spaced Repetition Scheduler (FSRS) v4.5 - simplified Swift port.
struct FSRS {
    // Default weights (from FSRS references)
    var w: [Double] = [0.4872, 1.4003, 3.7145, 13.8206, 5.1618, 1.2298, 0.8975, 0.031, 1.6474, 0.1367, 1.0461, 2.1072, 0.0793, 0.3246, 1.587, 0.2272, 2.8755]
    var targetRetention: Double = 0.90

    private func daysBetween(_ from: Date, _ to: Date) -> Double {
        max(0, to.timeIntervalSince(from) / 86400.0)
    }

    private func retrievability(t days: Double, stability S: Double) -> Double {
        let DECAY = -0.5
        let FACTOR = 19.0 / 81.0
        if S <= 0 { return 0.0 }
        return pow(1.0 + FACTOR * (days / S), DECAY)
    }

    private func intervalForRetention(r: Double, stability S: Double) -> Double {
        let DECAY = -0.5
        let FACTOR = 19.0 / 81.0
        let base = pow(r, 1.0/DECAY) - 1.0
        return max(0.01, (S / FACTOR) * base)
    }

    private func initialStability(for grade: ReviewGrade) -> Double {
        switch grade {
        case .again: return w[0]
        case .hard:  return w[1]
        case .good:  return w[2]
        case .easy:  return w[3]
        }
    }

    private func initialDifficulty(for grade: ReviewGrade) -> Double {
        let base = w[4]
        let slope = w[5]
        return base - (Double(grade.rawValue) - 3.0) * slope
    }

    private func updateDifficulty(D: Double, grade: ReviewGrade) -> Double {
        let w6 = w[6]
        let w7 = w[7]
        let D0_good = w[4]
        let raw = D - w6 * (Double(grade.rawValue) - 3.0)
        return w7 * D0_good + (1 - w7) * raw
    }

    private func successStability(D: Double, S: Double, R: Double, grade: ReviewGrade) -> Double {
        let w8 = w[8], w9 = w[9], w10 = w[10], w15 = w[14], w16 = w[15]
        var mult = exp(w8) * (11.0 - D) * pow(S, -w9) * (exp(w10 * (1.0 - R)) - 1.0)
        if grade == .hard { mult *= w15 }
        if grade == .easy { mult *= w16 }
        let inc = max(0.0, mult + 1.0)
        return max(0.01, S * inc)
    }

    private func failStability(D: Double, S: Double, R: Double) -> Double {
        let w11 = w[11], w12 = w[12], w13 = w[13], w14 = w[16]
        let base = w11 * pow(D, -w12) * (pow(S + 1.0, w13) - 1.0)
        return max(0.01, base * exp(w14 * (1.0 - R)))
    }

    mutating func schedule(now: Date, previous: CardState?, grade: ReviewGrade) -> (CardState, Double) {
        var state = previous ?? CardState(questionID: UUID())
        let lastDate = previous?.lastReviewed ?? now
        let t = daysBetween(lastDate, now)
        let S = max(0.01, previous?.stability ?? 0.0)
        let D = previous?.difficulty ?? 5.0
        let R = (S > 0) ? retrievability(t: t, stability: S) : 0.0

        var newS: Double
        var newD: Double

        if previous == nil {
            newS = initialStability(for: grade)
            newD = initialDifficulty(for: grade)
        } else {
            if grade == .again {
                newS = failStability(D: D, S: S, R: R)
                newD = updateDifficulty(D: D, grade: grade)
            } else {
                newD = updateDifficulty(D: D, grade: grade)
                newS = successStability(D: newD, S: S, R: R, grade: grade)
            }
        }

        let dueInDays = intervalForRetention(r: targetRetention, stability: newS)

        var updated = state
        updated.stability = newS
        updated.difficulty = min(10.0, max(1.0, newD))
        updated.lastReviewed = now
        if grade == .again {
            updated.due = Calendar.current.date(byAdding: .minute, value: 10, to: now) ?? now
        } else {
            updated.due = now.addingTimeInterval(dueInDays * 86400.0)
        }
        updated.reps += 1
        if grade == .again { updated.lapses += 1 }
        return (updated, dueInDays)
    }
}
