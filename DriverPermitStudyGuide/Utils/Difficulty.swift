
// Utils/Difficulty.swift
import Foundation

enum DifficultyLevel: String, Codable, CaseIterable, Identifiable {
    case easy, medium, hard
    var id: String { rawValue }
    var label: String {
        switch self {
        case .easy: return "Easy"
        case .medium: return "Medium"
        case .hard: return "Hard"
        }
    }
}

struct DifficultyHeuristics {
    // Phrases that make a choice obviously wrong in many DMV contexts
    static let obviousPhrases: [String] = [
        "bright sunny day",
        "greet a friend",
        "honk and continue",
        "ignore",
        "business as usual",
        "speed up",
        "at any time",
        "it doesn’t matter",
        "any direction; it doesn’t matter",
        "only at night",
        "without stopping if clear"
    ]

    static func numbers(in text: String) -> [Double] {
        // crude extraction of numbers like 500, 1.5, and units we care about
        var values: [Double] = []
        let pattern = #"([0-9]+(?:\.[0-9]+)?)"#

        if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
            let ns = text as NSString
            let matches = regex.matches(in: text, options: [], range: NSRange(location: 0, length: ns.length))
            for m in matches {
                if m.numberOfRanges > 1 {
                    let s = ns.substring(with: m.range(at: 1))
                    if let v = Double(s) { values.append(v) }
                }
            }
        }
        return values
    }

    static func tokenSet(_ s: String) -> Set<String> {
        let bad = CharacterSet.alphanumerics.inverted
        return Set(s.lowercased().components(separatedBy: bad).filter { !$0.isEmpty })
    }

    static func jaccard(_ a: Set<String>, _ b: Set<String>) -> Double {
        if a.isEmpty && b.isEmpty { return 1.0 }
        let inter = a.intersection(b).count
        let union = a.union(b).count
        if union == 0 { return 0.0 }
        return Double(inter) / Double(union)
    }

    static func hasObviousPhrase(_ s: String) -> Bool {
        let low = s.lowercased()
        for p in obviousPhrases {
            if low.contains(p) { return true }
        }
        return false
    }

    static func estimatedDifficulty(for q: Question) -> DifficultyLevel {
        // Compute a rough score based on answer set characteristics
        let answers = q.choices.map { $0.text }
        let corrects = Set(q.correctIndices)
        // assume single correct for this app
        guard let correctIndex = corrects.first, corrects.count == 1, correctIndex < answers.count else {
            return .medium
        }
        let correct = answers[correctIndex]

        let nums = answers.map { numbers(in: $0) }
        let hasNum = nums.map { !$0.isEmpty }
        let correctHasNum = hasNum[correctIndex]

        // Trivial elimination: only the correct option has any numeric value
        if correctHasNum && hasNum.enumerated().filter({ $0.element }).count == 1 {
            return .easy
        }

        // Obvious phrases in distractors
        let obviousCount = answers.enumerated().filter { idx, text in
            idx != correctIndex && hasObviousPhrase(text)
        }.count
        if obviousCount >= 2 {
            return .easy
        }

        // Lexical similarity: if two or more distractors are wildly dissimilar from the prompt & correct, easier
        let correctTokens = tokenSet(correct)
        let promptTokens = tokenSet(q.prompt)
        let base = correctTokens.union(promptTokens)
        let lowSimilar = answers.enumerated().filter { idx, text in
            if idx == correctIndex { return false }
            let sim = jaccard(tokenSet(text), base)
            return sim < 0.15
        }.count
        if lowSimilar >= 2 {
            return .easy
        }

        // Hard: numeric options clustered near each other
        if correctHasNum {
            let correctVals = nums[correctIndex]
            if let c = correctVals.first {
                let others = nums.enumerated().compactMap { idx, arr -> Double? in
                    if idx == correctIndex { return nil }
                    return arr.first
                }
                // Consider within 25% of the correct value as "near"
                let near = others.filter { v in
                    let denom = max(1.0, c)
                    return abs(v - c) / denom <= 0.25
                }.count
                if near >= 2 { return .hard }
                if near == 1 { return .medium }
            }
        }

        // Default medium if not obviously easy or hard
        return .medium
    }
}
