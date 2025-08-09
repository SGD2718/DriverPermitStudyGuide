
// Models/CardState.swift
import Foundation

enum ReviewGrade: Int, Codable {
    case again = 1, hard = 2, good = 3, easy = 4
}

struct CardState: Codable {
    // Short-term learning steps index; nil when graduated to review
    var learningIndex: Int? = nil
    var questionID: UUID
    var difficulty: Double = 5.0
    var stability: Double = 0.0
    var lastReviewed: Date? = nil
    var due: Date = Date()
    var reps: Int = 0
    var lapses: Int = 0
}

struct ReviewLog: Codable, Identifiable {
    var id: UUID = .init()
    var questionID: UUID
    var timestamp: Date
    var grade: ReviewGrade
    var wasCorrect: Bool
    var intervalDays: Double
    var prevStability: Double
    var newStability: Double
    var prevDifficulty: Double
    var newDifficulty: Double
}
