
# DriverPermitStudyGuide (macOS, SwiftUI)

Local permit practice app with FSRS spaced repetition and immediate feedback.

## Build
1. In Xcode: File → New → Project → macOS App (SwiftUI).
2. Drag the `Models/`, `SRS/`, `Data/`, `Views/`, `Utils/` source folders into the project (copy if needed).
3. Add the `Resources/QuestionBank.json` to the app target (optional).
4. Run. Import a JSON bank via the app menu (Import Question Bank…).

## Notes
- Uses `ObservableObject` from Combine. Ensure the `DataStore` file imports Combine.
- Data persists under Application Support: ~/Library/Application Support/DriverPermitStudyGuide
- License: Questions derived from the California Driver’s Handbook (CC BY-NC 4.0).

Built 2025-08-08T21:06:13.098434Z
