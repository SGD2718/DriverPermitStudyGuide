
// Views/Sidebar.swift
import SwiftUI

struct Sidebar: View {
    var body: some View {
        List {
            NavigationLink(destination: LearnView()) { Label("Learn", systemImage: "brain.head.profile") }
            NavigationLink(destination: SettingsView()) { Label("Settings", systemImage: "gear") }
        }.listStyle(.sidebar)
    }
}
