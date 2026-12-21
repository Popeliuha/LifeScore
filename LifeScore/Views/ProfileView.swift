import SwiftUI
import SwiftData

/// Life score, health (HP) and the five stats.
struct ProfileView: View {
    @Query private var completions: [HabitCompletion]
    @Query(sort: \Metric.displayOrder) private var metrics: [Metric]

    private let startingHP = 10

    /// Replays HP day by day over habits marked "affects HP". The maximum
    /// grows whenever HP goes past it and never shrinks. Within a day gains
    /// count before losses, so a run and two cigarettes on 10/10 give 9/11.
    /// HP can go below 0; the bar then stays empty.
    private var health: (current: Int, max: Int) {
        var days: [Date: (gain: Int, loss: Int)] = [:]
        for completion in completions {
            guard let habit = completion.habit, habit.affectsHP else { continue }
            let points = habit.score * completion.count
            let day = DateHelpers.startOfDay(completion.date)
            if points > 0 {
                days[day, default: (0, 0)].gain += points
            } else {
                days[day, default: (0, 0)].loss += points
            }
        }

        var current = startingHP
        var maxHP = startingHP
        for day in days.keys.sorted() {
            let change = days[day]!
            current += change.gain
            maxHP = max(maxHP, current)
            current += change.loss
        }
        return (current, maxHP)
    }

    /// Each stat works like the life score, limited to its own habits:
    /// sum of score × count, so harmful habits tied to it pull it down.
    private var statPoints: [Stat: Int] {
        var points: [Stat: Int] = [:]
        for completion in completions {
            guard let habit = completion.habit else { continue }
            for stat in habit.stats {
                points[stat, default: 0] += habit.score * completion.count
            }
        }
        return points
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    ScoreHeaderView()
                    healthCard
                    if !metrics.isEmpty {
                        metricsCard
                    }
                    statsCard
                }
                .padding()
            }
            .navigationTitle("Профіль")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    /// Green above half, yellow at half or below, red and crossed out at 0 or below.
    private func heartIcon(current: Int, max: Int) -> some View {
        let fraction = max > 0 ? Double(current) / Double(max) : 0
        let isEmpty = current <= 0
        let color: Color = isEmpty ? .lifeRed : (fraction > 0.5 ? .lifeGreen : .yellow)
        return Image(systemName: isEmpty ? "heart.slash.fill" : "heart.fill")
            .foregroundStyle(color)
    }

    private var healthCard: some View {
        let hp = health

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                HStack(spacing: 8) {
                    heartIcon(current: hp.current, max: hp.max)
                    Text("HP")
                }
                .font(.title3.bold())
                Spacer()
                Text("\(hp.current) / \(hp.max)")
                    .font(.title3.bold())
                    .fontDesign(.rounded)
                    .monospacedDigit()
                    .foregroundStyle(hp.current < 0 ? Color.lifeRed : Color.primary)
            }
            ProgressBar(
                fraction: hp.max > 0 ? Double(hp.current) / Double(hp.max) : 0,
                color: .yellow,
                height: 14
            )
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))
    }

    /// Latest value of each metric (weight…) and the day it was entered.
    private var metricsCard: some View {
        VStack(spacing: 14) {
            ForEach(metrics) { metric in
                MetricSummary(metric: metric)
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))
    }

    private var statsCard: some View {
        VStack(spacing: 16) {
            ForEach(Stat.allCases) { stat in
                StatRow(stat: stat, points: statPoints[stat] ?? 0)
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))
    }
}

/// Latest value of a metric, plus how it compares with a week and a month
/// before. Weigh-ins are not daily, so "a week ago" is the entry closest to
/// that day within ±3 days, and "a month ago" within ±7 days.
private struct MetricSummary: View {
    let metric: Metric

    private var unitSuffix: String { metric.unit.isEmpty ? "" : " \(metric.unit)" }

    var body: some View {
        let latest = metric.entries.max { $0.date < $1.date }

        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Circle()
                    .fill(Color.purple)
                    .frame(width: 8, height: 8)
                Text(metric.name)
                    .font(.headline)
                Spacer()
                if let latest {
                    Text(dayLabel(latest.date))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(MetricEntry.format(latest.value) + unitSuffix)
                        .font(.title3.bold())
                        .fontDesign(.rounded)
                        .monospacedDigit()
                } else {
                    Text("–")
                        .font(.title3.bold())
                        .foregroundStyle(.secondary)
                }
            }

            if let latest {
                ForEach(comparisons(from: latest), id: \.self) { line in
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.leading, 16)
                }
            }
        }
    }

    private func comparisons(from latest: MetricEntry) -> [String] {
        let periods: [(Calendar.Component, Int, String)] = [
            (.weekOfYear, 3, "тиждень тому"),
            (.month, 7, "місяць тому"),
        ]
        return periods.compactMap { component, tolerance, label in
            let target = DateHelpers.adding(component, -1, to: latest.date)
            let candidates = metric.entries.filter {
                $0 !== latest && abs(DateHelpers.daysBetween($0.date, target)) <= tolerance
            }
            guard let past = candidates.min(by: {
                abs(DateHelpers.daysBetween($0.date, target)) < abs(DateHelpers.daysBetween($1.date, target))
            }) else { return nil }
            return describe(latest.value - past.value, since: label)
        }
    }

    /// "на 1,2 кг менше, ніж тиждень тому"
    private func describe(_ difference: Double, since label: String) -> String {
        if abs(difference) < 0.005 {
            return "стільки ж, як \(label)"
        }
        let amount = MetricEntry.format(abs(difference)) + unitSuffix
        return "на \(amount) \(difference > 0 ? "більше" : "менше"), ніж \(label)"
    }

    private func dayLabel(_ date: Date) -> String {
        if DateHelpers.isToday(date) { return "сьогодні" }
        return date.formatted(.dateTime.day().month(.abbreviated).locale(Locale(identifier: "uk_UA")))
    }
}

private struct StatRow: View {
    let stat: Stat
    let points: Int

    var body: some View {
        HStack(spacing: 12) {
            StatChip(stat: stat)
            Spacer()
            Text("\(points)")
                .font(.title3.bold())
                .fontDesign(.rounded)
                .monospacedDigit()
        }
    }
}

private struct ProgressBar: View {
    let fraction: Double
    let color: Color
    let height: CGFloat

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(color.opacity(0.18))
                Capsule()
                    .fill(color)
                    .frame(width: geometry.size.width * min(max(fraction, 0), 1))
            }
        }
        .frame(height: height)
        .animation(.easeOut, value: fraction)
    }
}
