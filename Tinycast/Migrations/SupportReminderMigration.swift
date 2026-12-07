import Foundation

/// Retires the support reminder: its schedule file, its default, and its settings.json key.
enum SupportReminderMigration {
    static let retiredKey = "general.supportReminders"

    static func run(
        settingsFileEnabled: Bool,
        defaults: UserDefaults = .standard,
        applicationSupport: URL = AppPaths.applicationSupport(),
        settingsFile: URL = AppPaths.settingsFile()
    ) {
        defaults.removeObject(forKey: "supportReminders")
        try? FileManager.default.removeItem(
            at: applicationSupport.appendingPathComponent("support-reminder.json"))
        guard settingsFileEnabled,
            let data = try? Data(contentsOf: settingsFile), let migrated = migrated(data)
        else { return }
        try? migrated.write(to: settingsFile.resolvingSymlinksInPath(), options: .atomic)
    }

    /// Nil when the key is absent or the file has other problems, which the import must report.
    static func migrated(_ data: Data) -> Data? {
        guard let parsed = try? SettingsFileFormat.parse(data),
            parsed.issues == [.unknownSetting(retiredKey)]
        else { return nil }
        return SettingsFileFormat.render(parsed.values)
    }
}
