import SwiftUI

/// A stat's name on a capsule in the stat's colour.
struct StatChip: View {
    let stat: Stat
    var isCompact = false
    /// Unselected chips are drawn as an outline, for pickers.
    var isSelected = true

    /// Near-black on the coloured capsule, the stat's colour on an outline.
    private var ink: Color {
        isSelected ? Color(white: 0.08) : stat.color
    }

    /// 16 device-pixel steps of 1 pt (2/3 pt when compact): the colour
    /// icons are 16×16; the mono ones are 9×9 at 5/3 and 4/3 pt.
    private var iconSize: CGFloat {
        switch PixelStatIcon.style {
        case .color: isCompact ? 32.0 / 3.0 : 16
        case .mono: isCompact ? 12 : 15
        }
    }

    var body: some View {
        // HStack rather than Label: List widens a Label's icon-to-title gap.
        HStack(spacing: isCompact ? 3 : 5) {
            PixelStatIcon(stat: stat, ink: ink, size: iconSize)
            Text(stat.title)
        }
            .font(isCompact ? .caption2.weight(.semibold) : .subheadline.weight(.semibold))
            .foregroundStyle(ink)
            .padding(.horizontal, isCompact ? 6 : 10)
            .padding(.vertical, isCompact ? 2 : 4)
            .background {
                if isSelected {
                    // Lightened a little so near-black text reads well on every colour.
                    Capsule().fill(stat.color.blended(with: .white, by: 0.22))
                } else {
                    Capsule().strokeBorder(stat.color, lineWidth: 1.5)
                }
            }
            .lineLimit(1)
            .fixedSize()
    }
}
