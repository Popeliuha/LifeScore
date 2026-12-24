import SwiftUI

/// A character attribute a habit can feed. Stored on Habit by raw value,
/// so cases may be added later but existing raw values must not change.
enum Stat: String, CaseIterable, Identifiable {
    case strength
    case agility
    case intelligence
    case charisma
    case endurance

    var id: String { rawValue }

    var title: String {
        switch self {
        case .strength: tr("stat.strength")
        case .agility: tr("stat.agility")
        case .intelligence: tr("stat.intelligence")
        case .charisma: tr("stat.charisma")
        case .endurance: tr("stat.endurance")
        }
    }

    var icon: String {
        switch self {
        case .strength: "dumbbell.fill"
        case .agility: "figure.gymnastics"
        case .intelligence: "brain.head.profile"
        case .charisma: "bolt.heart.fill"
        case .endurance: "figure.run"
        }
    }

    var color: Color {
        switch self {
        case .strength: .lifeRed
        case .agility: Color(red: 0.47, green: 0.72, blue: 0.20)       // warm green, a bit lighter than lifeGreen
        case .intelligence: Color(red: 0.16, green: 0.56, blue: 1.0)   // a touch lighter blue
        case .charisma: .orange
        case .endurance: Color(red: 0.55, green: 0.47, blue: 0.93)     // lavender-blue violet
        }
    }
}

extension Color {
    /// The "doing well" green of the profile (life score, HP heart):
    /// warmer and deeper than the system green.
    static let lifeGreen = Color(red: 0.42, green: 0.64, blue: 0.16)

    /// The slightly burgundy red of Strength, paired with lifeGreen
    /// for good vs harmful habits (and the app icon).
    static let lifeRed = Color(red: 0.82, green: 0.15, blue: 0.24)
}
