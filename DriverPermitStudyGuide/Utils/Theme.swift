
// Utils/Theme.swift
import SwiftUI
#if os(macOS)
import AppKit
#endif

struct Theme {
    static let bgGradient = LinearGradient(
        colors: [
            Color(nsColor: .windowBackgroundColor).opacity(0.9),
            Color.accentColor.opacity(0.08)
        ],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    // Cross‑platform card background
    static let cardBG: Color = {
        #if os(macOS)
        return Color(nsColor: .underPageBackgroundColor) // good neutral card bg on macOS
        #else
        return Color(UIColor.secondarySystemBackground)   // iOS
        #endif
    }()

    static let correct = Color.green
    static let incorrect = Color.red
    static let selection = Color.accentColor.opacity(0.18)
    static let outline = Color.primary.opacity(0.08)
}

struct Card<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    var body: some View {
        content
            .padding(20)
            .background(Theme.cardBG)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.outline, lineWidth: 1))
            .shadow(color: .black.opacity(0.08), radius: 12, x: 0, y: 6)
    }
}
