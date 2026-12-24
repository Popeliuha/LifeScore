import SwiftUI
import SwiftData
import Charts

/// A chart of one habit or metric over a month or a year.
struct StatsView: View {
    enum Period: String, CaseIterable, Identifiable {
        case month
        case year

        var id: Self { self }

        var title: String {
            switch self {
            case .month: tr("statistics.month")
            case .year: tr("statistics.year")
            }
        }
    }

    enum Subject: Hashable {
        case habit(PersistentIdentifier)
        case metric(PersistentIdentifier)
    }

    /// One bar or point: `label` is the x value for a year ("січ"),
    /// `day` for a month (1…31).
    private struct Point: Identifiable {
        let id: Int
        let label: String
        let day: Double
        let value: Double
    }

    @Query(sort: \Habit.displayOrder) private var habits: [Habit]
    @Query(sort: \Metric.displayOrder) private var metrics: [Metric]

    @State private var period: Period = DebugLaunch.value("statsPeriod") == "year" ? .year : .month
    @State private var anchor = Date()
    @State private var subject: Subject?
    /// Direction of the last period change, for the slide animation.
    @State private var movingForward = true

    /// Until the user picks something: the first metric (weight), or the
    /// first habit when there are no metrics.
    private var defaultSubject: Subject? {
        if let name = DebugLaunch.value("statsSubject") {
            if let habit = habits.first(where: { $0.name == name }) { return .habit(habit.persistentModelID) }
            if let metric = metrics.first(where: { $0.name == name }) { return .metric(metric.persistentModelID) }
        }
        if let metric = metrics.first { return .metric(metric.persistentModelID) }
        return habits.first.map { .habit($0.persistentModelID) }
    }

    private var selectedHabit: Habit? {
        guard case .habit(let id) = subject ?? defaultSubject else { return nil }
        return habits.first { $0.persistentModelID == id }
    }

    private var selectedMetric: Metric? {
        guard case .metric(let id) = subject ?? defaultSubject else { return nil }
        return metrics.first { $0.persistentModelID == id }
    }

    /// Days of the month, or first days of the months of the year.
    private var buckets: [Date] {
        switch period {
        case .month: DateHelpers.daysInMonth(startingAt: DateHelpers.startOfMonth(anchor))
        case .year: DateHelpers.monthsInYear(startingAt: DateHelpers.startOfYear(anchor))
        }
    }

    private func bucketIndex(of date: Date) -> Int? {
        switch period {
        case .month:
            guard DateHelpers.isSameMonth(date, anchor) else { return nil }
            return buckets.firstIndex { DateHelpers.isSameDay($0, date) }
        case .year:
            guard DateHelpers.isSameYear(date, anchor) else { return nil }
            return buckets.firstIndex { DateHelpers.isSameMonth($0, date) }
        }
    }

    private func label(for index: Int) -> String {
        switch period {
        case .month: DateHelpers.dayNumber(buckets[index])
        case .year: DateHelpers.monthShort(buckets[index])
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Picker(tr("statistics.period"), selection: $period) {
                        ForEach(Period.allCases) { period in
                            Text(period.title).tag(period)
                        }
                    }
                    .pickerStyle(.segmented)

                    periodNavigation
                    subjectPicker

                    ZStack {
                        Group {
                            if let habit = selectedHabit {
                                habitSection(habit)
                            } else if let metric = selectedMetric {
                                metricSection(metric)
                            } else {
                                ContentUnavailableView(tr("common.noHabits"), systemImage: "chart.bar")
                            }
                        }
                        .id(periodKey)
                        .transition(.asymmetric(
                            insertion: .move(edge: movingForward ? .trailing : .leading),
                            removal: .move(edge: movingForward ? .leading : .trailing)
                        ))
                    }
                    .clipped()
                }
                .padding()
            }
            .simultaneousGesture(periodSwipe)
            .navigationTitle(tr("tab.stats"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Controls

    private var periodNavigation: some View {
        HStack {
            Button { shift(by: -1) } label: {
                Image(systemName: "chevron.left")
            }
            Spacer()
            Text(period == .month ? DateHelpers.monthTitle(anchor) : DateHelpers.yearTitle(anchor))
                .font(.headline)
            Spacer()
            Button { shift(by: 1) } label: {
                Image(systemName: "chevron.right")
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 4)
    }

    private func shift(by value: Int) {
        movingForward = value > 0
        withAnimation(.easeInOut(duration: 0.25)) {
            anchor = DateHelpers.adding(period == .month ? .month : .year, value, to: anchor)
        }
    }

    /// Identifies what the chart shows, so a change slides the chart and summary.
    private var periodKey: String {
        let start = period == .month ? DateHelpers.startOfMonth(anchor) : DateHelpers.startOfYear(anchor)
        return "\(period.rawValue)-\(start.timeIntervalSince1970)"
    }

    /// Same as the checklist: dragging right shows the previous period,
    /// dragging left the next one.
    private var periodSwipe: some Gesture {
        DragGesture(minimumDistance: 30)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                guard abs(dx) > 60, abs(dx) > abs(dy) * 1.5 else { return }
                shift(by: dx > 0 ? -1 : 1)
            }
    }

    private var subjectPicker: some View {
        Menu {
            Section(tr("statistics.habits")) {
                ForEach(habits) { habit in
                    Button(habit.displayName) { subject = .habit(habit.persistentModelID) }
                }
            }
            if !metrics.isEmpty {
                Section(tr("habits.metrics")) {
                    ForEach(metrics) { metric in
                        Button(metric.displayName) { subject = .metric(metric.persistentModelID) }
                    }
                }
            }
        } label: {
            HStack(spacing: 10) {
                if let habit = selectedHabit {
                    HabitDot(colors: habit.dotColors, size: 10)
                    Text(habit.displayName)
                } else if let metric = selectedMetric {
                    HabitDot(colors: [Metric.dotColor], size: 10)
                    Text(metric.displayName)
                }
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .font(.headline)
            .foregroundStyle(.primary)
            .padding()
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))
        }
        .tint(.primary)
    }

    // MARK: - Habit

    private func habitPoints(_ habit: Habit) -> [Point] {
        var totals = Array(repeating: 0, count: buckets.count)
        for completion in habit.completions {
            if let index = bucketIndex(of: completion.date) {
                totals[index] += completion.count
            }
        }
        return totals.indices.map { index in
            Point(id: index, label: label(for: index), day: Double(index + 1), value: Double(totals[index]))
        }
    }

    private func habitSection(_ habit: Habit) -> some View {
        let points = habitPoints(habit)
        let color: Color = habit.isHarmful ? .lifeRed : .lifeGreen
        let total = Int(points.reduce(0) { $0 + $1.value })
        let activeDays = Set(habit.completions.compactMap { completion -> Date? in
            bucketIndex(of: completion.date) == nil ? nil : DateHelpers.startOfDay(completion.date)
        }).count

        return VStack(spacing: 20) {
            // The year day by day comes first: it is the more telling view.
            if period == .year {
                heatmapCard(counts: dayCounts(habit.completions.map { ($0.date, $0.count) }), color: color)
            }

            chartCard(isEmpty: total == 0) {
                if period == .month {
                    Chart(points) { point in
                        BarMark(x: .value(tr("statistics.axis.day"), point.day), y: .value(tr("statistics.axis.times"), point.value), width: .fixed(6))
                            .foregroundStyle(color.gradient)
                            .cornerRadius(3)
                    }
                    .chartXAxis { dayAxis }
                    .chartXScale(domain: dayDomain)
                    .chartYAxis { countAxis }
                } else {
                    Chart(points) { point in
                        BarMark(x: .value(tr("statistics.month"), point.label), y: .value(tr("statistics.axis.times"), point.value))
                            .foregroundStyle(color.gradient)
                            .cornerRadius(4)
                    }
                    .chartXAxis { monthAxis }
                    .chartYAxis { countAxis }
                }
            }

            summaryCard {
                summaryRow(tr("statistics.total"), "\(total)")
                summaryRow(tr("statistics.daysMarked"), tr("statistics.xOfY", activeDays, elapsedDays))
                summaryRow(tr("statistics.scoreImpact"), signed(total * habit.score))
                if period == .year, let best = points.max(by: { $0.value < $1.value }), best.value > 0 {
                    summaryRow(habit.isHarmful ? tr("statistics.worstMonth") : tr("statistics.bestMonth"), "\(best.label) · \(Int(best.value))")
                }
            }
        }
    }

    /// Days of the period up to today (all of them for a past period).
    private var elapsedDays: Int {
        let today = DateHelpers.startOfDay(Date())
        switch period {
        case .month:
            return buckets.filter { $0 <= today }.count
        case .year:
            let yearStart = DateHelpers.startOfYear(anchor)
            let yearEnd = DateHelpers.adding(.year, 1, to: yearStart)
            let end = min(yearEnd, DateHelpers.adding(.day, 1, to: today))
            return max(DateHelpers.daysBetween(yearStart, end), 0)
        }
    }

    // MARK: - Metric

    /// A point per day with a value (month) or the average of each month (year).
    private func metricPoints(_ metric: Metric) -> [Point] {
        var sums = Array(repeating: 0.0, count: buckets.count)
        var counts = Array(repeating: 0, count: buckets.count)
        for entry in metric.entries {
            if let index = bucketIndex(of: entry.date) {
                sums[index] += entry.value
                counts[index] += 1
            }
        }
        return buckets.indices.compactMap { index in
            guard counts[index] > 0 else { return nil }
            return Point(id: index, label: label(for: index), day: Double(index + 1), value: sums[index] / Double(counts[index]))
        }
    }

    private func metricSection(_ metric: Metric) -> some View {
        let points = metricPoints(metric)
        let values = points.map(\.value)
        let unit = metric.unit.isEmpty ? "" : " \(metric.displayUnit)"

        return VStack(spacing: 20) {
            // The year day by day comes first: it is the more telling view.
            if period == .year {
                heatmapCard(counts: dayCounts(metric.entries.map { ($0.date, 1) }), color: Metric.dotColor)
            }

            chartCard(isEmpty: points.isEmpty) {
                if period == .month {
                    Chart(points) { point in
                        LineMark(x: .value(tr("statistics.axis.day"), point.day), y: .value(metric.displayName, point.value))
                        PointMark(x: .value(tr("statistics.axis.day"), point.day), y: .value(metric.displayName, point.value))
                    }
                    .foregroundStyle(Metric.dotColor)
                    .chartXAxis { dayAxis }
                    .chartXScale(domain: dayDomain)
                    .chartYScale(domain: .automatic(includesZero: false))
                } else {
                    Chart(points) { point in
                        LineMark(x: .value(tr("statistics.month"), point.label), y: .value(metric.displayName, point.value))
                        PointMark(x: .value(tr("statistics.month"), point.label), y: .value(metric.displayName, point.value))
                    }
                    .foregroundStyle(Metric.dotColor)
                    .chartXScale(domain: buckets.indices.map(label(for:)))
                    .chartXAxis { monthAxis }
                    .chartYScale(domain: .automatic(includesZero: false))
                }
            }

            if let first = values.first, let last = values.last,
               let low = values.min(), let high = values.max() {
                summaryCard {
                    summaryRow(tr("statistics.min"), MetricEntry.format(low) + unit)
                    summaryRow(tr("statistics.average"), MetricEntry.format(values.reduce(0, +) / Double(values.count)) + unit)
                    summaryRow(tr("statistics.max"), MetricEntry.format(high) + unit)
                    if values.count > 1 {
                        let change = last - first
                        summaryRow(tr("statistics.change"), (change > 0 ? "+" : change < 0 ? "−" : "") + MetricEntry.format(abs(change)) + unit)
                    }
                }
            }
        }
    }

    // MARK: - Year heatmap

    /// Totals per day of the shown year.
    private func dayCounts(_ marks: [(Date, Int)]) -> [Date: Int] {
        var counts: [Date: Int] = [:]
        for (date, count) in marks where DateHelpers.isSameYear(date, anchor) {
            counts[DateHelpers.startOfDay(date), default: 0] += count
        }
        return counts
    }

    private func heatmapCard(counts: [Date: Int], color: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(tr("statistics.yearByDay"))
                .font(.headline)
            YearHeatmap(year: anchor, counts: counts, color: color)
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Building blocks

    private var dayAxis: some AxisContent {
        AxisMarks(values: [1, 5, 10, 15, 20, 25]) { _ in
            AxisGridLine()
            AxisValueLabel(anchor: .top)
        }
    }

    /// Counts are whole numbers: no "0,5" marks.
    private var countAxis: some AxisContent {
        AxisMarks(position: .trailing) { value in
            if let number = value.as(Double.self), number == number.rounded() {
                AxisGridLine()
                AxisValueLabel("\(Int(number))")
            }
        }
    }

    private var monthAxis: some AxisContent {
        AxisMarks { _ in
            AxisValueLabel()
                .font(.caption2)
        }
    }

    /// Day numbers 1…n with room for the first and last bars.
    private var dayDomain: ClosedRange<Double> {
        0.5 ... Double(buckets.count) + 0.5
    }

    private func chartCard<Content: View>(isEmpty: Bool, @ViewBuilder content: () -> Content) -> some View {
        content()
            .frame(height: 240)
            .overlay {
                if isEmpty {
                    Text(tr("statistics.noData"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.background.secondary, in: Capsule())
                }
            }
            .padding()
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))
    }

    private func summaryCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 12) {
            content()
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))
    }

    private func summaryRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.headline)
                .monospacedDigit()
        }
    }

    private func signed(_ value: Int) -> String {
        value > 0 ? "+\(value)" : value < 0 ? "−\(-value)" : "0"
    }
}
