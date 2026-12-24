import SwiftUI
import SwiftData

struct ScoreHeaderView: View {
    @Query private var completions: [HabitCompletion]

    /// Starts at 0: the sum of score × count over every mark.
    private var totalScore: Int {
        completions.reduce(0) { $0 + ($1.habit?.score ?? 0) * $1.count }
    }

    private var scoreColor: Color {
        if totalScore > 0 { return .lifeGreen }
        if totalScore < 0 { return .lifeRed }
        return .primary
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(tr("profile.lifeScore"))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            Text("\(totalScore)")
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .foregroundStyle(scoreColor)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
    }
}