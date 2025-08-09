
// Data/DataStore.swift
import Foundation
import Combine

final class DataStore: ObservableObject {
    // Core state
    @Published private(set) var questions: [Question] = []
    @Published private(set) var cardStates: [UUID: CardState] = [:]
    @Published private(set) var logs: [ReviewLog] = []

    // Scheduling
    @Published var targetRetention: Double = 0.90 {
        didSet { fsrs.targetRetention = targetRetention }
    }
    @Published var learningSteps: [Int] = [1, 8]          // minutes for brand-new cards
    @Published var batchSize: Int = 30                    // max new cards introduced into rotation at once

    // Difficulty filter
    @Published var difficultyFilter: DifficultyLevel? = nil // nil = All
    @Published var excludeTooEasy: Bool = true

    // Error surface
    @Published var lastError: String? = nil

    private let fm = FileManager.default
    private var fsrs = FSRS()

    // MARK: - Persistence URLs & Payloads
    private var statesURL: URL { FilePaths.appSupportDir.appendingPathComponent("CardStates.json") }
    private var logsURL: URL { FilePaths.appSupportDir.appendingPathComponent("ReviewLogs.json") }
    private var settingsURL: URL { FilePaths.appSupportDir.appendingPathComponent("Settings.json") }

    private struct StateRecord: Codable {
        let id: UUID
        let state: CardState
    }

    private struct SettingsPayload: Codable {
        var targetRetention: Double
        var learningSteps: [Int]
        var batchSize: Int
        var difficultyFilter: DifficultyLevel?
        var excludeTooEasy: Bool
    }

    init() {
        loadPersistedState()
        loadQuestions()
    }

    // MARK: - Loading Questions (robust + repair)
    func loadQuestions() {
        lastError = nil
        let appURL = FilePaths.questionBankURL
        let bundled = Bundle.main.url(forResource: "QuestionBank", withExtension: "json")

        func decode(_ url: URL) throws -> [Question] {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode([Question].self, from: data)
        }

        // Prefer Application Support
        if fm.fileExists(atPath: appURL.path) {
            do {
                let qs = try decode(appURL)
                questions = qs.shuffled()
                return
            } catch {
                lastError = "Couldn’t read QuestionBank.json in Application Support (\(error.localizedDescription)). Attempting repair from bundled copy."
                let backupURL = appURL.deletingLastPathComponent().appendingPathComponent("QuestionBank_backup.json")
                _ = try? fm.removeItem(at: backupURL)
                _ = try? fm.copyItem(at: appURL, to: backupURL)
                if let bundled {
                    do {
                        try fm.removeItem(at: appURL)
                        try fm.copyItem(at: bundled, to: appURL)
                        let qs = try decode(appURL)
                        questions = qs
                        return
                    } catch {
                        // Fall through
                    }
                }
            }
        }

        // Try bundled + cache to Application Support
        if let bundled {
            do {
                let qs = try decode(bundled)
                questions = qs
                do {
                    if fm.fileExists(atPath: appURL.path) { try fm.removeItem(at: appURL) }
                    try fm.copyItem(at: bundled, to: appURL)
                } catch {
                    lastError = "Loaded from bundle but couldn’t cache to Application Support: \(error.localizedDescription)"
                }
                return
            } catch {
                lastError = "Bundled QuestionBank.json failed to decode: \(error.localizedDescription)"
            }
        }

        questions = []
    }

    func reloadFromDisk() { loadQuestions() }

    func resetBankFromBundle() {
        let appURL = FilePaths.questionBankURL
        if let bundled = Bundle.main.url(forResource: "QuestionBank", withExtension: "json") {
            do {
                if fm.fileExists(atPath: appURL.path) { try fm.removeItem(at: appURL) }
                try fm.copyItem(at: bundled, to: appURL)
                loadQuestions()
            } catch {
                lastError = "Reset failed: \(error.localizedDescription)"
            }
        } else {
            lastError = "No bundled QuestionBank.json found."
        }
    }

    /// Import a JSON question bank and cache it to Application Support for next launch
    /// - Parameter url: URL to a JSON file containing an array of `Question`
    func importQuestionBank(from url: URL) throws {
        // Decode questions from the provided file
        let data = try Data(contentsOf: url)
        let qs = try JSONDecoder().decode([Question].self, from: data)

        // Replace in-memory questions
        self.questions = qs

        // Reconcile progress/logs to only include cards that still exist
        let validIDs = Set(qs.map { $0.id })
        self.cardStates = self.cardStates.filter { validIDs.contains($0.key) }
        self.logs = self.logs.filter { validIDs.contains($0.questionID) }

        // Ensure Application Support exists
        do {
            try fm.createDirectory(at: FilePaths.appSupportDir, withIntermediateDirectories: true)
        } catch {
            // Non-fatal; we'll still try to write, but surface the error
            lastError = "Could not create Application Support directory: \(error.localizedDescription)"
        }

        // Persist a copy of the imported bank so the app reloads it next launch
        let dest = FilePaths.questionBankURL
        if fm.fileExists(atPath: dest.path) {
            try fm.removeItem(at: dest)
        }
        try fm.copyItem(at: url, to: dest)

        // Save state/settings/logs
        persist()
    }

    // MARK: - Load persisted state
    private func loadPersistedState() {
        do {
            try fm.createDirectory(at: FilePaths.appSupportDir, withIntermediateDirectories: true)
        } catch {
            lastError = "Could not create Application Support directory: \(error.localizedDescription)"
        }

        // Load card states
        if fm.fileExists(atPath: statesURL.path) {
            do {
                let data = try Data(contentsOf: statesURL)
                let records = try JSONDecoder().decode([StateRecord].self, from: data)
                var dict: [UUID: CardState] = [:]
                for r in records { dict[r.id] = r.state }
                self.cardStates = dict
            } catch {
                lastError = "Failed to load saved progress: \(error.localizedDescription)"
            }
        }

        // Load logs
        if fm.fileExists(atPath: logsURL.path) {
            do {
                let data = try Data(contentsOf: logsURL)
                let restored = try JSONDecoder().decode([ReviewLog].self, from: data)
                self.logs = restored
            } catch {
                lastError = "Failed to load review logs: \(error.localizedDescription)"
            }
        }

        // Load settings
        if fm.fileExists(atPath: settingsURL.path) {
            do {
                let data = try Data(contentsOf: settingsURL)
                let s = try JSONDecoder().decode(SettingsPayload.self, from: data)
                self.targetRetention = s.targetRetention
                self.learningSteps = s.learningSteps
                self.batchSize = s.batchSize
                self.difficultyFilter = s.difficultyFilter
                self.excludeTooEasy = s.excludeTooEasy
            } catch {
                lastError = "Failed to load settings: \(error.localizedDescription)"
            }
        }
    }

    // MARK: - Counters
    func totalCount() -> Int { questions.count }

    func newCount() -> Int {
        questions.filter { cardStates[$0.id] == nil }.count
    }

    func dueCount(now: Date = .now) -> Int {
        questions.filter { (cardStates[$0.id]?.due ?? .distantPast) <= now }.count
    }

    // MARK: - Difficulty & Flags
    func estimatedDifficulty(for q: Question) -> DifficultyLevel {
        return DifficultyHeuristics.estimatedDifficulty(for: q)
    }

    private func passesDifficultyFilter(_ q: Question) -> Bool {
        let level = estimatedDifficulty(for: q)
        if excludeTooEasy && level == .easy { return false }
        if let f = difficultyFilter {
            return level == f
        }
        return true
    }

    func isLearning(_ q: Question) -> Bool {
        if let st = cardStates[q.id] { return st.learningIndex != nil }
        return false
    }

    func isReview(_ q: Question) -> Bool {
        if let st = cardStates[q.id] {
            return st.learningIndex == nil && st.reps > 0
        }
        return false
    }

    // MARK: - Next Card Selection
    func next(after currentID: UUID?, now: Date = .now) -> Question? {
        if questions.isEmpty { return nil }

        // Learning due first
        let learningDue = questions.filter {
            guard passesDifficultyFilter($0) else { return false }
            if let st = cardStates[$0.id], st.learningIndex != nil {
                return st.due <= now
            }
            return false
        }
        .sorted {
            (cardStates[$0.id]?.due ?? .distantPast) < (cardStates[$1.id]?.due ?? .distantPast)
        }
        if let q = avoidRepeat(currentID, from: learningDue) { return q }

        // Review due next
        let reviewDue = questions.filter {
            guard passesDifficultyFilter($0) else { return false }
            if let st = cardStates[$0.id], st.learningIndex == nil, st.reps > 0 {
                return st.due <= now
            }
            return false
        }
        .sorted {
            (cardStates[$0.id]?.due ?? .distantPast) < (cardStates[$1.id]?.due ?? .distantPast)
        }
        if let q = avoidRepeat(currentID, from: reviewDue) { return q }

        // Introduce new if under batch
        let introducedCount = cardStates.count
        if introducedCount < batchSize {
            if let unseen = questions.first(where: { cardStates[$0.id] == nil && passesDifficultyFilter($0) }) {
                return unseen
            }
        }

        // Otherwise, pick earliest due known card to avoid dead-ends
        let allKnown = questions.filter { cardStates[$0.id] != nil }
            .sorted {
                (cardStates[$0.id]?.due ?? .distantFuture) < (cardStates[$1.id]?.due ?? .distantFuture)
            }

        if let q = avoidRepeat(currentID, from: allKnown) { return q }

        return nil
    }

    private func avoidRepeat(_ currentID: UUID?, from list: [Question]) -> Question? {
        guard !list.isEmpty else { return nil }
        if let cur = currentID, list.count > 1 {
            if let idx = list.firstIndex(where: { $0.id == cur }) {
                var copy = list
                copy.remove(at: idx)
                return copy.first ?? list.first
            }
        }
        return list.first
    }

    // MARK: - Review & Scheduling
    func review(question: Question, wasCorrect: Bool, grade: ReviewGrade, now: Date = .now) {
        let prev = cardStates[question.id] ?? CardState(questionID: question.id)
        var (updated, interval) = fsrs.schedule(now: now, previous: prev, grade: grade)

        // Initial learning steps for brand-new or learning cards
        let isBrandNew = (prev.lastReviewed == nil)
        var learningIdx = prev.learningIndex

        if isBrandNew || learningIdx != nil {
            let steps = learningSteps
            var nextIdx = (learningIdx ?? -1)

            if grade == .again {
                nextIdx = 0
            } else {
                nextIdx += 1
            }

            if nextIdx < steps.count {
                updated.learningIndex = nextIdx
                let minutes = steps[nextIdx]
                updated.due = Calendar.current.date(byAdding: .minute, value: minutes, to: now) ?? now.addingTimeInterval(Double(minutes) * 60)
                interval = Double(minutes) / 1440.0
            } else {
                // Graduate from learning; keep FSRS due
                updated.learningIndex = nil
            }
        } else {
            // Review card: optionally tighten the "Again" interval
            if grade == .again {
                let minutes = 10
                updated.due = Calendar.current.date(byAdding: .minute, value: minutes, to: now) ?? now.addingTimeInterval(Double(minutes) * 60)
                interval = Double(minutes) / 1440.0
            }
        }

        cardStates[question.id] = updated

        logs.append(ReviewLog(
            questionID: question.id,
            timestamp: now,
            grade: grade,
            wasCorrect: wasCorrect,
            intervalDays: interval,
            prevStability: prev.stability,
            newStability: updated.stability,
            prevDifficulty: prev.difficulty,
            newDifficulty: updated.difficulty
        ))
        persist()
    }

    // MARK: - Persistence (states/logs); implement as your project already defines
    @MainActor
    func resetProgress() {
        cardStates.removeAll()
        logs.removeAll()
        persist()
    }

    func persist() {
        do {
            try fm.createDirectory(at: FilePaths.appSupportDir, withIntermediateDirectories: true)
        } catch {
            lastError = "Could not create Application Support directory: \(error.localizedDescription)"
        }

        // Persist card states as an array of records (safer than UUID-keyed dict for JSON)
        do {
            let records = cardStates.map { StateRecord(id: $0.key, state: $0.value) }
            let data = try JSONEncoder().encode(records)
            try data.write(to: statesURL, options: .atomic)
        } catch {
            lastError = "Failed to save progress: \(error.localizedDescription)"
        }

        // Persist logs
        do {
            let data = try JSONEncoder().encode(logs)
            try data.write(to: logsURL, options: .atomic)
        } catch {
            lastError = "Failed to save review logs: \(error.localizedDescription)"
        }

        // Persist settings
        do {
            let payload = SettingsPayload(
                targetRetention: targetRetention,
                learningSteps: learningSteps,
                batchSize: batchSize,
                difficultyFilter: difficultyFilter,
                excludeTooEasy: excludeTooEasy
            )
            let data = try JSONEncoder().encode(payload)
            try data.write(to: settingsURL, options: .atomic)
        } catch {
            lastError = "Failed to save settings: \(error.localizedDescription)"
        }
    }
}
