import SwiftUI

/// A stat's name on a capsule in the stat's colour.
struct StatChip: View {
    let stat: Stat
    var isCompact = false
    /// Unselected chips are drawn as an outline, for pickers.
    var isSelected = true

    var body: some View {
        // HStack rather than Label: List widens a Label's icon-to-title gap.
        HStack(spacing: isCompact ? 3 : 5) {
            Image(systemName: stat.icon)
            Text(stat.title)
        }
            .font(isCompact ? .caption2.weight(.semibold) : .subheadline.weight(.semibold))
            .foregroundStyle(isSelected ? Color.white : stat.color)
            .padding(.horizontal, isCompact ? 6 : 10)
            .padding(.vertical, isCompact ? 2 : 4)
            .background {
                if isSelected {
                    Capsule().fill(stat.color.opacity(0.85))
                } else {
                    Capsule().strokeBorder(stat.color, lineWidth: 1.5)
                }
            }
            .lineLimit(1)
            .fixedSize()
    }
}
