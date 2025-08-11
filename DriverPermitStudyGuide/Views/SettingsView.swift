
// Views/SettingsView.swift
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: DataStore

    var body: some View {
        Form {
            Section("Practice") {
//                Picker("Difficulty", selection: Binding(
//                    get: { store.difficultyFilter },
//                    set: { store.difficultyFilter = $0 }
//                )) {
//                    Text("All").tag(DifficultyLevel?.none)
//                    ForEach(DifficultyLevel.allCases) { lvl in
//                        Text(lvl.label).tag(DifficultyLevel?.some(lvl))
//                    }
//                }
//                .pickerStyle(.menu)

//                Toggle("Hide trivial", isOn: Binding(
//                    get: { store.excludeTooEasy },
//                    set: { store.excludeTooEasy = $0 }
//                ))

                Stepper(
                    "Active new batch: \(store.batchSize)",
                    value: Binding(
                        get: { store.batchSize },
                        set: { store.batchSize = $0 }
                    ),
                    in: 10...100, step: 5
                )

                HStack {
                    Text("Learning steps (min):")
                    Spacer()
                    Text(store.learningSteps.map(String.init).joined(separator: ", "))
                        .foregroundColor(.secondary)
                }
            }

            Section("Scheduling") {
                Slider(value: Binding(
                    get: { store.targetRetention },
                    set: { store.targetRetention = $0 }
                ), in: 0.80...0.97, step: 0.01) {
                    Text("Target retention")
                } minimumValueLabel: {
                    Text("0.80")
                } maximumValueLabel: {
                    Text("0.97")
                }
                Text("Target retention: \(Int(store.targetRetention * 100))%")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }

            Section("Danger Zone") {
                Button(role: .destructive) {
                    store.resetProgress()
                } label: {
                    Label("Reset Progress", systemImage: "arrow.counterclockwise")
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}
