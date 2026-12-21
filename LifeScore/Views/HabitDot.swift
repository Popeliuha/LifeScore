import SwiftUI

/// A small round marker in one or more colours, split into equal vertical
/// stripes with hard edges (two colours make a half-and-half dot).
struct HabitDot: View {
    let colors: [Color]
    var size: CGFloat = 8

    var body: some View {
        Circle()
            .fill(Self.splitFill(colors))
            .frame(width: size, height: size)
    }

    private static func splitFill(_ colors: [Color]) -> LinearGradient {
        let share = 1.0 / Double(max(colors.count, 1))
        let stops = colors.enumerated().flatMap { index, color in
            [
                Gradient.Stop(color: color, location: Double(index) * share),
                Gradient.Stop(color: color, location: Double(index + 1) * share),
            ]
        }
        return LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
    }
}

extension Habit {
    /// Stat colours; yellow when the habit only changes HP; very light grey when neither.
    var dotColors: [Color] {
        if !stats.isEmpty { return stats.map(\.color) }
        return [affectsHP ? .yellow : Color(.systemGray5)]
    }
}

extension Metric {
    static let dotColor = Color.purple
}
