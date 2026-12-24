import SwiftUI

/// A whole year day by day, in the style of a GitHub contributions graph:
/// a column per week (Monday on top), a square per day, brighter the more
/// times it was marked. On a phone 53 columns would be specks, so the year is
/// drawn in two rows of weeks, January–June above July–December.
struct YearHeatmap: View {
    /// Any day of the year to draw.
    let year: Date
    /// Times marked (or 1 for "has an entry") per start of day.
    let counts: [Date: Int]
    let color: Color

    private static let gap: CGFloat = 0.18      // of a cell
    private static let labelRows: CGFloat = 1.5 // month label height, in cells
    private static let bandGap: CGFloat = 0.9   // between the two halves, in cells

    private var yearStart: Date { DateHelpers.startOfYear(year) }
    private var gridStart: Date { DateHelpers.startOfWeek(yearStart) }

    private var days: [Date] {
        let end = DateHelpers.adding(.year, 1, to: yearStart)
        let count = DateHelpers.daysBetween(yearStart, end)
        return (0 ..< count).map { DateHelpers.adding(.day, $0, to: yearStart) }
    }

    private var weekCount: Int {
        let lastDay = DateHelpers.adding(.day, -1, to: DateHelpers.adding(.year, 1, to: yearStart))
        return DateHelpers.daysBetween(gridStart, lastDay) / 7 + 1
    }

    /// Weeks in the top band; the first week of July starts the bottom one.
    private var splitWeek: Int {
        let july = DateHelpers.adding(.month, 6, to: yearStart)
        return DateHelpers.daysBetween(gridStart, july) / 7
    }

    private var columns: Int { max(splitWeek, weekCount - splitWeek) }

    private var heightInCells: CGFloat {
        2 * (Self.labelRows + 7) + Self.bandGap
    }

    var body: some View {
        Canvas { context, size in
            let cell = size.width / CGFloat(columns)
            let square = cell * (1 - Self.gap)
            let maxCount = max(counts.values.max() ?? 1, 1)
            let empty = Color.secondary.opacity(0.16)
            let today = DateHelpers.startOfDay(Date())

            for day in days {
                let offset = DateHelpers.daysBetween(gridStart, day)
                let week = offset / 7
                let weekday = offset % 7
                let bottom = week >= splitWeek
                let column = bottom ? week - splitWeek : week
                let bandTop = bottom ? (Self.labelRows + 7 + Self.bandGap) * cell : 0
                let rect = CGRect(
                    x: CGFloat(column) * cell,
                    y: bandTop + (Self.labelRows + CGFloat(weekday)) * cell,
                    width: square,
                    height: square
                )
                let path = Path(roundedRect: rect, cornerRadius: square * 0.22)

                let fill: Color
                if day > today {
                    fill = empty.opacity(0.4)
                } else if let count = counts[day], count > 0 {
                    // One mark is already clearly coloured; more get brighter.
                    let strength = 0.45 + 0.55 * Double(count) / Double(maxCount)
                    fill = color.opacity(strength)
                } else {
                    fill = empty
                }
                context.fill(path, with: .color(fill))
                if day == today {
                    context.stroke(path, with: .color(.primary.opacity(0.7)), lineWidth: max(1, cell * 0.1))
                }

                // Month name above the column of its first day.
                if DateHelpers.dayNumber(day) == "1" {
                    let label = Text(DateHelpers.monthShort(day))
                        .font(.system(size: max(9, cell * 0.85), weight: .medium))
                        .foregroundStyle(.secondary)
                    let labelColumn = weekday == 0 ? column : column + 1
                    context.draw(
                        label,
                        at: CGPoint(x: CGFloat(labelColumn) * cell, y: bandTop + Self.labelRows * cell * 0.45),
                        anchor: .leading
                    )
                }
            }
        }
        .aspectRatio(CGFloat(columns) / heightInCells, contentMode: .fit)
        .accessibilityLabel(tr("statistics.yearByDay"))
    }
}
