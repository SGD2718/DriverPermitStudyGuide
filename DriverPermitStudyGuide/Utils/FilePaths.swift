
// Utils/FilePaths.swift
import Foundation

enum FilePaths {
    static var appSupportDir: URL {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("DriverPermitStudyGuide", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }
    static var stateURL: URL { appSupportDir.appendingPathComponent("state.json") }
    static var reviewLogURL: URL { appSupportDir.appendingPathComponent("reviews.json") }
    static var questionBankURL: URL { appSupportDir.appendingPathComponent("QuestionBank.json") }
}
