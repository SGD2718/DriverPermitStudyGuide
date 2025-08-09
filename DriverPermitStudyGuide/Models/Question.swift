// Models/Question.swift
import Foundation

struct Question: Codable, Identifiable, Hashable {
    struct Choice: Codable, Hashable { var text: String }

    var id: UUID
    var prompt: String
    var choices: [Choice]
    var correctIndices: [Int]
    var explanation: String
    var tags: [String]
    var source: String?
    let choiceOrder: [Int]

    enum CodingKeys: String, CodingKey {
        case id, prompt, choices, correctIndices, explanation, tags, source
    }

    init(id: UUID,
         prompt: String,
         choices: [Choice],
         correctIndices: [Int],
         explanation: String,
         tags: [String],
         source: String? = nil) {
        self.id = id
        self.prompt = prompt
        self.choices = choices
        self.correctIndices = correctIndices
        self.explanation = explanation
        self.tags = tags
        self.source = source
        self.choiceOrder = choices.indices.shuffled()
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

        choiceOrder = choices.indices.shuffled()
    }
}
