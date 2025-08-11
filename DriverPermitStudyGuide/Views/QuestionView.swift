
// Views/QuestionView.swift
import SwiftUI

struct QuestionView: View {
    let question: Question
    @Binding var selection: Int?
    var showFeedback: Bool
    var isCorrect: Bool

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                Text(question.prompt)
                    .font(.title3).bold()
                    .textSelection(.enabled)
                    .padding(.bottom, 2)

                VStack(spacing: 8) {
                    ForEach(question.choiceOrder, id: \.self) { orderIdx in
                        AnswerRow(
                            label: letter(for: orderIdx.letterIndex),
                            text: question.choices[orderIdx.index].text,
                            isSelected: selection == orderIdx.index,
                            isAnswer: question.correctIndices.contains(orderIdx.index),
                            showFeedback: showFeedback
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            guard !showFeedback else { return }

                            withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                                selection = orderIdx.index
                            }
                        }
                        
                        .keyboardShortcut(KeyEquivalent(Character(String(orderIdx.letterIndex+1))), modifiers: [])
                    }
                }
            }
        }
    }

    private func letter(for idx: Int) -> String {
        let letters = ["A","B","C","D","E","F"]
        return (idx < letters.count) ? letters[idx] : "\(idx+1)"
    }
}

struct AnswerRow: View {
    let label: String
    let text: String
    let isSelected: Bool
    let isAnswer: Bool
    let showFeedback: Bool

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(badgeColor)
                    .frame(width: 26, height: 26)
                Text(label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
            }
            Text(text)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if showFeedback {
                Image(systemName: isAnswer ? "checkmark.circle.fill" : (isSelected ? "xmark.circle.fill" : ""))
                    .foregroundColor(isAnswer ? Theme.correct : Theme.incorrect)
            }
        }
        .padding(12)
        .background(rowBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isSelected ? Color.accentColor.opacity(0.6) : Theme.outline, lineWidth: isSelected ? 2 : 1))
        .animation(.spring(response: 0.25, dampingFraction: 0.9), value: isSelected)
    }

    private var rowBackground: some ShapeStyle {
        if showFeedback {
            if isAnswer { return AnyShapeStyle(Theme.correct.opacity(0.15)) }
            if isSelected && !isAnswer { return AnyShapeStyle(Theme.incorrect.opacity(0.12)) }
        }
        return AnyShapeStyle(Theme.selection.opacity(isSelected ? 1.0 : 0.0))
    }

    private var badgeColor: Color {
        if showFeedback {
            if isAnswer { return Theme.correct }
            if isSelected && !isAnswer { return Theme.incorrect }
        }
        return .accentColor
    }
}
