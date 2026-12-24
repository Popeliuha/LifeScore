import SwiftUI
import SwiftData

/// One week at a time: days across the top, habits and metrics down the side.
/// Swipe sideways (or use the arrows) to change week.
struct ChecklistView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Habit.displayOrder) private var habits: [Habit]
    @Query private var completions: [HabitCompletion]
    @Query(sort: \Metric.displayOrder) private var metrics: [Metric]
    @Query private var metricEntries: [MetricEntry]

    @State private var currentWeek = DateHelpers.startOfWeek(Date())
    /// Direction of the last week change, for the slide animation.
    @State private var movingForward = true
    @State private var countTarget: CountTarget?
    @State private var countInput = ""
    @State private var metricTarget: MetricTarget?
    @State private var metricInput = ""

    private let nameColumnWidth: CGFloat = 116
    private let rowHeight: CGFloat = 40
    private let circleSize: CGFloat = 26

    private var days: [Date] {
        DateHelpers.daysInWeek(startingAt: currentWeek)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                WeekNavigationView(
                    weekStart: currentWeek,
                    onPrevious: { changeWeek(by: -1) },
                    onNext: { changeWeek(by: 1) },
                    onToday: { goToThisWeek() }
                )
                Divider()

                if habits.isEmpty && metrics.isEmpty {
                    emptyState
                } else {
                    weekTable
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .alert(
                countTarget?.habit.displayName ?? "",
                isPresented: Binding(
                    get: { countTarget != nil },
                    set: { if !$0 { countTarget = nil } }
                ),
                presenting: countTarget
            ) { target in
                TextField(tr("checklist.count.title"), text: $countInput)
                    .keyboardType(.numberPad)
                Button(tr("common.cancel"), role: .cancel) {}
                Button(tr("common.save")) {
                    if let value = Int(countInput.trimmingCharacters(in: .whitespaces)) {
                        setCount(value, habit: target.habit, day: target.day)
                    }
                }
            } message: { _ in
                Text(tr("checklist.count.message"))
            }
            .alert(
                metricTarget?.metric.displayName ?? "",
                isPresented: Binding(
                    get: { metricTarget != nil },
                    set: { if !$0 { metricTarget = nil } }
                ),
                presenting: metricTarget
            ) { target in
                TextField(target.metric.unit.isEmpty ? tr("checklist.value.title") : target.metric.displayUnit, text: $metricInput)
                    .keyboardType(.decimalPad)
                Button(tr("common.cancel"), role: .cancel) {}
                Button(tr("common.save")) {
                    saveMetricInput(for: target)
                }
            } message: { _ in
                Text(tr("checklist.value.message"))
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label(tr("common.noHabits"), systemImage: "star")
        } description: {
            Text(tr("checklist.empty.message"))
        } actions: {
            Button(tr("checklist.empty.button")) {
                AppRouter.shared.selectedTab = .settings
            }
        }
        .frame(maxHeight: .infinity)
    }

    // MARK: - Week table

    private var weekTable: some View {
        GeometryReader { geometry in
            let cellWidth = max((geometry.size.width - nameColumnWidth) / 7, 0)

            ZStack {
                VStack(spacing: 0) {
                    dayHeaderRow(cellWidth: cellWidth)
                    Divider()
                    ScrollViewReader { proxy in
                    ScrollView(.vertical) {
                        VStack(spacing: 0) {
                            if !metrics.isEmpty {
                                ForEach(metrics) { metric in
                                    metricRow(metric, cellWidth: cellWidth)
                                }
                                Divider().padding(.vertical, 4)
                            }
                            ForEach(habits) { habit in
                                habitRow(habit, cellWidth: cellWidth)
                            }
                        }
                        .padding(.bottom, 16)
                        Color.clear.frame(height: 1).id("bottom")
                    }
                    .onAppear {
                        if DebugLaunch.screen == "checklist-bottom" {
                            proxy.scrollTo("bottom", anchor: .bottom)
                        }
                    }
                    }
                }
                .id(currentWeek)
                .transition(.asymmetric(
                    insertion: .move(edge: movingForward ? .trailing : .leading),
                    removal: .move(edge: movingForward ? .leading : .trailing)
                ))
            }
            .clipped()
            .contentShape(Rectangle())
            .simultaneousGesture(weekSwipe)
        }
    }

    /// Dragging right brings the previous week in from the left, dragging left
    /// brings the next one in from the right, like turning pages.
    private var weekSwipe: some Gesture {
        DragGesture(minimumDistance: 30)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                guard abs(dx) > 60, abs(dx) > abs(dy) * 1.5 else { return }
                changeWeek(by: dx > 0 ? -1 : 1)
            }
    }

    private func dayHeaderRow(cellWidth: CGFloat) -> some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: nameColumnWidth, height: 1)
            ForEach(days, id: \.self) { day in
                let isToday = DateHelpers.isToday(day)
                let isFuture = DateHelpers.isFuture(day)
                VStack(spacing: 3) {
                    Text(DateHelpers.weekdayShort(day))
                        .font(.caption2)
                        .foregroundStyle(isToday ? Color.accentColor : .secondary)
                    Text(DateHelpers.dayNumber(day))
                        .font(.subheadline.weight(isToday ? .bold : .regular))
                        .foregroundStyle(isToday ? Color.white : isFuture ? Color.secondary : Color.primary)
                        .frame(width: 28, height: 28)
                        .background {
                            if isToday { Circle().fill(Color.accentColor) }
                        }
                }
                .frame(width: cellWidth)
            }
        }
        .padding(.vertical, 6)
    }

    private func habitRow(_ habit: Habit, cellWidth: CGFloat) -> some View {
        HStack(spacing: 0) {
            rowTitle(habit.displayName, dotColors: habit.dotColors)
            ForEach(days, id: \.self) { day in
                habitToggle(habit: habit, day: day)
                    .frame(width: cellWidth, height: rowHeight)
                    .background(todayTint(day))
            }
        }
    }

    private func metricRow(_ metric: Metric, cellWidth: CGFloat) -> some View {
        HStack(spacing: 0) {
            rowTitle(metric.unit.isEmpty ? metric.displayName : "\(metric.displayName), \(metric.displayUnit)", dotColors: [Metric.dotColor])
            ForEach(days, id: \.self) { day in
                metricCell(metric: metric, day: day)
                    .frame(width: cellWidth, height: rowHeight)
                    .background(todayTint(day))
            }
        }
    }

    private func rowTitle(_ title: String, dotColors: [Color]) -> some View {
        HStack(spacing: 6) {
            HabitDot(colors: dotColors)
            Text(title)
                .font(.subheadline)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.leading, 12)
        .frame(width: nameColumnWidth, height: rowHeight, alignment: .leading)
    }

    private func todayTint(_ day: Date) -> Color {
        DateHelpers.isToday(day) ? Color.accentColor.opacity(0.08) : Color.clear
    }

    // MARK: - Cells

    /// Tap toggles done / not done, long press asks for an exact count.
    private func habitToggle(habit: Habit, day: Date) -> some View {
        let count = completion(habit: habit, day: day)?.count ?? 0
        let color: Color = habit.isHarmful ? .lifeRed : .lifeGreen
        let isFuture = DateHelpers.isFuture(day)

        return ZStack {
            Circle()
                .stroke(color, lineWidth: 1.5)
                .frame(width: circleSize, height: circleSize)
            if count > 0 {
                Circle()
                    .fill(color)
                    .frame(width: circleSize, height: circleSize)
                if count == 1 {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                } else {
                    Text("\(count)")
                        .font(.system(size: count > 9 ? 11 : 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                }
            }
        }
        // Future days: same colour, just faded, and they ignore taps.
        .opacity(isFuture ? 0.3 : 1)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            guard !isFuture else { return }
            setCount(count > 0 ? 0 : 1, habit: habit, day: day)
        }
        .onLongPressGesture(minimumDuration: 0.4) {
            guard !isFuture else { return }
            countInput = count > 0 ? String(count) : ""
            countTarget = CountTarget(habit: habit, day: day)
        }
        .sensoryFeedback(.impact(weight: .light), trigger: count)
    }

    /// Shows the day's value; tap asks for a new one.
    private func metricCell(metric: Metric, day: Date) -> some View {
        let value = entry(metric: metric, day: day)?.value
        let isFuture = DateHelpers.isFuture(day)

        return Text(value.map(MetricEntry.format) ?? "–")
            .font(.system(size: 13, weight: value == nil ? .regular : .semibold, design: .rounded))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(value == nil ? Color.secondary.opacity(0.5) : Color.blue)
            .opacity(isFuture ? 0.5 : 1)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .onTapGesture {
                guard !isFuture else { return }
                metricInput = value.map(MetricEntry.format) ?? ""
                metricTarget = MetricTarget(metric: metric, day: day)
            }
    }

    // MARK: - Week navigation

    private func changeWeek(by weeks: Int) {
        movingForward = weeks > 0
        withAnimation(.easeInOut(duration: 0.25)) {
            currentWeek = DateHelpers.addingWeeks(weeks, to: currentWeek)
        }
    }

    private func goToThisWeek() {
        let thisWeek = DateHelpers.startOfWeek(Date())
        guard thisWeek != currentWeek else { return }
        movingForward = thisWeek > currentWeek
        withAnimation(.easeInOut(duration: 0.25)) {
            currentWeek = thisWeek
        }
    }

    // MARK: - Data

    private func entry(metric: Metric, day: Date) -> MetricEntry? {
        let dayStart = DateHelpers.startOfDay(day)
        return metricEntries.first { entry in
            guard let linked = entry.metric else { return false }
            return linked.persistentModelID == metric.persistentModelID
                && DateHelpers.isSameDay(entry.date, dayStart)
        }
    }

    /// Accepts both "72,5" and "72.5"; an empty field removes the value.
    private func saveMetricInput(for target: MetricTarget) {
        let text = metricInput
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: ",", with: ".")
        let existing = entry(metric: target.metric, day: target.day)

        if text.isEmpty {
            if let existing { modelContext.delete(existing) }
        } else if let value = Double(text) {
            if let existing {
                existing.value = value
            } else {
                modelContext.insert(
                    MetricEntry(date: DateHelpers.startOfDay(target.day), value: value, metric: target.metric)
                )
            }
        } else {
            return
        }
        try? modelContext.save()
    }

    private func completion(habit: Habit, day: Date) -> HabitCompletion? {
        let dayStart = DateHelpers.startOfDay(day)
        return completions.first { completion in
            guard let linked = completion.habit else { return false }
            return linked.persistentModelID == habit.persistentModelID
                && DateHelpers.isSameDay(completion.date, dayStart)
        }
    }

    /// Sets how many times the habit happened that day; 0 or less removes it.
    private func setCount(_ value: Int, habit: Habit, day: Date) {
        let newCount = min(value, 99)
        if let existing = completion(habit: habit, day: day) {
            if newCount <= 0 {
                modelContext.delete(existing)
            } else {
                existing.count = newCount
                existing.markedAt = Date()
            }
        } else if newCount > 0 {
            modelContext.insert(
                HabitCompletion(date: DateHelpers.startOfDay(day), count: newCount, habit: habit)
            )
        }
        try? modelContext.save()
    }
}

private struct CountTarget {
    let habit: Habit
    let day: Date
}

private struct MetricTarget {
    let metric: Metric
    let day: Date
}
