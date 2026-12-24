import Foundation

/// The starting habits and metrics with their names in both languages
/// (DefaultHabits.json). Seeded on the first launch; afterwards the same
/// pairs translate those names into the app's language when shown.
///
/// Users type a habit's name once, in any language. A name that matches a
/// pair here (in either language) is shown in the app's language; any other
/// name is shown exactly as typed.
struct DefaultContent: Decodable {
    struct HabitPreset: Decodable {
        let uk: String
        let en: String
        let score: Int
        let stats: [String]
        let affectsHP: Bool
    }

    struct MetricPreset: Decodable {
        let uk: String
        let en: String
        let unitUk: String
        let unitEn: String
    }

    let habits: [HabitPreset]
    let metrics: [MetricPreset]

    static let shared: DefaultContent = {
        guard let url = Bundle.main.url(forResource: "DefaultHabits", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let content = try? JSONDecoder().decode(DefaultContent.self, from: data)
        else { return DefaultContent(habits: [], metrics: []) }
        return content
    }()

    private static func pick(uk: String, en: String) -> String {
        AppLanguage.current == .en ? en : uk
    }

    func habitName(_ stored: String) -> String {
        guard let preset = habits.first(where: { $0.uk == stored || $0.en == stored }) else { return stored }
        return Self.pick(uk: preset.uk, en: preset.en)
    }

    func metricName(_ stored: String) -> String {
        guard let preset = metrics.first(where: { $0.uk == stored || $0.en == stored }) else { return stored }
        return Self.pick(uk: preset.uk, en: preset.en)
    }

    func unit(_ stored: String) -> String {
        guard let preset = metrics.first(where: { $0.unitUk == stored || $0.unitEn == stored }) else { return stored }
        return Self.pick(uk: preset.unitUk, en: preset.unitEn)
    }
}

extension Habit {
    /// The name in the app's language for a starting habit, otherwise as typed.
    var displayName: String { DefaultContent.shared.habitName(name) }
}

extension Metric {
    var displayName: String { DefaultContent.shared.metricName(name) }
    var displayUnit: String { DefaultContent.shared.unit(unit) }
}
