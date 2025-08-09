
// Views/LearnView.swift
import SwiftUI
import AppKit

struct LearnView: View {
    @EnvironmentObject var store: DataStore
    @State private var selection: Int? = nil
    @State private var showFeedback = false
    @State private var isCorrect = false
    @State private var current: Question?

    var body: some View {
        ZStack {
            Theme.bgGradient.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header

                    // Error banner lives INSIDE the view builder (not at file scope)
                    if let err = store.lastError {
                        ErrorBanner(text: err)
                    }

                    if let q = current {

HStack(spacing: 8) {
    if store.isLearning(q) {
        Tag("Learning")
    } else if store.isReview(q) {
        Tag("Review")
    } else {
        Tag("New")
    }
}.padding(.top, 2)

                        QuestionView(
                            question: q,
                            selection: $selection,
                            showFeedback: showFeedback,
                            isCorrect: isCorrect
                        )

                        if showFeedback {
                            feedbackPanel(for: q)
                                .transition(.opacity.combined(with: .scale))
                        }

                        controlBar
                            .padding(.top, 4)
                    } else {
                        Card {
                            VStack(spacing: 10) {
                                Text("No due questions right now.").font(.title3).bold()
                                Text("Import a JSON bank from the menu, or adjust your scheduling settings.")
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
                .frame(maxWidth: 860, alignment: .topLeading)
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .onAppear(perform: initialLoad)
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Permit Coach")
                    .font(.title).bold()
                HStack(spacing: 8) {
                    Tag("Due Now: \(store.dueCount())")
                    Tag("New Left: \(store.newCount())")
                    Tag("Total: \(store.totalCount())")
                }
            }
            

Spacer()
Button {
    #if os(macOS)
    // macOS 13+: Settings; older: Preferences. Try Settings first, then Preferences.
    if !NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil) {
        _ = NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
    }
    #endif
} label: {
    Image(systemName: "gearshape.fill")
        .imageScale(.large)
        .help("Settings… (⌘,)")
}
.buttonStyle(.borderless)
HStack(spacing: 10) {
    Picker("Difficulty", selection: $store.difficultyFilter) {
        Text("All").tag(DifficultyLevel?.none)
        ForEach(DifficultyLevel.allCases) { lvl in
            Text(lvl.label).tag(DifficultyLevel?.some(lvl))
        }
    }
    .pickerStyle(.menu)

    Toggle("Hide trivial", isOn: $store.excludeTooEasy)
        .toggleStyle(.switch)
}
.labelStyle(.titleAndIcon)
        }
    }

    @ViewBuilder private func feedbackPanel(for q: Question) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 6) {
                Text(isCorrect ? "Nice!" : "Let’s fix this").font(.headline)
                if !q.explanation.isEmpty {
                    Text(q.explanation)
                }
            }
        }
    }

    private var controlBar: some View {
        HStack(spacing: 10) {
            Button {
                checkAnswer()
            } label: {
                Label("Check", systemImage: "checkmark")
                    .frame(maxWidth: 160)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut("c", modifiers: [])

            Button {
                skipQuestion()
            } label: {
                Label("Skip", systemImage: "arrow.uturn.right")
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .keyboardShortcut("s", modifiers: [])

            Spacer(minLength: 6)

            Group {
                Button("Again")  { grade(.again) }
                Button("Hard")   { grade(.hard)  }
                Button("Good")   { grade(.good)  }
                Button("Easy")   { grade(.easy)  }
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(!showFeedback)

            Button {
                autoGradeAndNext()
            } label: {
                Label(showFeedback ? "Next" : "Next", systemImage: "chevron.right.circle.fill")
                    .font(.title3)
                    .padding(.horizontal, 6)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!showFeedback)

            // Hidden keyboard shortcuts for Return/Space primary action:
            Button(action: { primaryKeyAction() }) { EmptyView() }
                .keyboardShortcut(.return, modifiers: [])
                .hidden()

            Button(action: { primaryKeyAction() }) { EmptyView() }
                .keyboardShortcut(.space, modifiers: [])
                .hidden()
        }
    }

    // MARK: - Actions
    private func initialLoad() { loadNext() }

    private func loadNext() {
        current = store.next(after: current?.id)
        selection = nil
        showFeedback = false
    }

    private func checkAnswer() {
        guard let q = current, let s = selection else { return }
        isCorrect = Set(q.correctIndices) == Set([s])
        withAnimation(.spring(response: 0.30, dampingFraction: 0.85)) {
            showFeedback = true
        }
    }

    private func grade(_ g: ReviewGrade) {
        guard let q = current else { return }
        store.review(question: q, wasCorrect: isCorrect, grade: g)
        loadNext()
    }

    private func primaryKeyAction() {
        if showFeedback { autoGradeAndNext() } else { checkAnswer() }
    }

    private func autoGradeAndNext() {
        let g: ReviewGrade = isCorrect ? .good : .again
        grade(g)
    }

    private func skipQuestion() {
        isCorrect = false
        grade(.hard)
    }
}

struct Tag: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.footnote).bold()
            .padding(.vertical, 5).padding(.horizontal, 8)
            .background(Color.accentColor.opacity(0.12))
            .clipShape(Capsule())
    }
}

// Simple error banner
struct ErrorBanner: View {
    let text: String
    var body: some View {
        Card {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.yellow)
                Text(text).font(.callout)
                Spacer()
            }
        }
    }
}
