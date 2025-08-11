// Models/Question.swift
import Foundation

struct Question: Codable, Identifiable, Hashable {
    struct Choice: Codable, Hashable { var text: String }
    struct OrderIndex: Hashable { var letterIndex: Int; var index: Int }

    var id: UUID
    var prompt: String
    var choices: [Choice]
    var correctIndices: [Int]
    var explanation: String
    var tags: [String]
    var source: String?
    let choiceOrder: [OrderIndex]

    enum CodingKeys: String, CodingKey {
        case id, prompt, choices, correctIndices, explanation, tags, source
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try c.decode(UUID.self, forKey: .id)
        prompt = try c.decode(String.self, forKey: .prompt)
        choices = try c.decode([Choice].self, forKey: .choices)
        correctIndices = try c.decode([Int].self, forKey: .correctIndices)
        explanation = try c.decode(String.self, forKey: .explanation)
        tags = try c.decode([String].self, forKey: .tags)
        source = try c.decodeIfPresent(String.self, forKey: .source)

        choiceOrder = choices.indices.shuffled().enumerated().map(OrderIndex.init)
    }
}
