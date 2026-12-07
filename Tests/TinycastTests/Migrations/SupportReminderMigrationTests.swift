import Foundation
import Testing

@testable import Tinycast

@MainActor
struct SupportReminderMigrationTests {
    @Test func stripsTheRetiredKeyAndKeepsEveryOtherValue() throws {
        let data = Data(
            """
            {
              "general": {
                "popToRootSeconds": 30,
                "supportReminders": false
              }
            }
            """.utf8)
        let migrated = try #require(SupportReminderMigration.migrated(data))
        let parsed = try SettingsFileFormat.parse(migrated)
        #expect(parsed.issues.isEmpty)
        #expect(parsed.values == [.popToRootTimeout: .number(30)])
    }

    @Test func leavesAFileWithoutTheKeyOrWithOtherProblemsToTheImport() {
        let clean = Data(#"{ "general": { "popToRootSeconds": 30 } }"#.utf8)
        let mixed = Data(#"{ "general": { "supportReminders": true, "bogus": 1 } }"#.utf8)
        #expect(SupportReminderMigration.migrated(clean) == nil)
        #expect(SupportReminderMigration.migrated(mixed) == nil)
        #expect(SupportReminderMigration.migrated(Data("not json".utf8)) == nil)
    }

    @Test func removesTheScheduleFileTheDefaultAndTheSettingsFileKey() throws {
        let scratch = try ScratchDirectory("support-migration")
        let defaults = try ScratchDefaults("support-migration")
        defaults.defaults.set(false, forKey: "supportReminders")
        let schedule = scratch.url.appendingPathComponent("support-reminder.json")
        try Data("{}".utf8).write(to: schedule)
        let settingsFile = scratch.url.appendingPathComponent("settings.json")
        try Data(#"{ "general": { "supportReminders": false } }"#.utf8).write(to: settingsFile)

        SupportReminderMigration.run(
            settingsFileEnabled: true, defaults: defaults.defaults,
            applicationSupport: scratch.url, settingsFile: settingsFile)

        #expect(defaults.defaults.object(forKey: "supportReminders") == nil)
        #expect(!FileManager.default.fileExists(atPath: schedule.path))
        let parsed = try SettingsFileFormat.parse(Data(contentsOf: settingsFile))
        #expect(parsed.issues.isEmpty)
        #expect(parsed.values.isEmpty)

        SupportReminderMigration.run(
            settingsFileEnabled: true, defaults: defaults.defaults,
            applicationSupport: scratch.url, settingsFile: settingsFile)
        #expect(try SettingsFileFormat.parse(Data(contentsOf: settingsFile)).values.isEmpty)
    }
}
