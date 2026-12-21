import SwiftUI

struct WeekNavigationView: View {
    let weekStart: Date
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onToday: () -> Void

    var body: some View {
        HStack {
            Button(action: onPrevious) {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(.plain)

            Spacer()

            Text(DateHelpers.weekTitle(startingAt: weekStart))
                .font(.headline)

            Spacer()

            Button(action: onNext) {
                Image(systemName: "chevron.right")
            }
            .buttonStyle(.plain)

            Button(action: onToday) {
                Image(systemName: "calendar")
            }
            .buttonStyle(.plain)
            .padding(.leading, 8)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
}
