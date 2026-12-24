import SwiftUI
import SwiftData

/// Life score, health (HP) and the five stats.
struct ProfileView: View {
    @Query private var completions: [HabitCompletion]
    @Query(sort: \Habit.displayOrder) private var habits: [Habit]
    @Query(sort: \Metric.displayOrder) private var metrics: [Metric]

    private let startingHP = 10

    /// Replays HP mark by mark over habits marked "affects HP": days in
    /// order, and within a day in the order the marks were made. The maximum
    /// grows whenever HP goes past it and never shrinks: on 9/10, a
    /// cigarette then two runs give 8/10 → 10/10, two runs then a cigarette
    /// 11/11 → 10/11. Marks with the same time (older data) count gains first.
    /// HP can go below 0; the bar then stays empty.
    private var health: (current: Int, max: Int) {
        let marks = completions
            .compactMap { completion -> (day: Date, at: Date, points: Int)? in
                guard let habit = completion.habit, habit.affectsHP else { return nil }
                return (DateHelpers.startOfDay(completion.date), completion.markedAt, habit.score * completion.count)
            }
            .sorted { a, b in
                if a.day != b.day { return a.day < b.day }
                if a.at != b.at { return a.at < b.at }
                return a.points > b.points
            }

        var current = startingHP
        var maxHP = startingHP
        for mark in marks {
            current += mark.points
            maxHP = max(maxHP, current)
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
            ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 24) {
                    ScoreHeaderView()
                    healthCard
                    if !metrics.isEmpty {
                        metricsCard
                    }
                    statsCard
                    let streaks = Streaks.achievements(for: habits)
                    if !streaks.isEmpty {
                        achievementsCard(streaks)
                    }
                }
                .padding()
                Color.clear.frame(height: 1).id("bottom")
            }
            .onAppear {
                if DebugLaunch.screen == "profile-bottom" {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        proxy.scrollTo("bottom", anchor: .bottom)
                    }
                }
            }
            }
            .navigationTitle(tr("tab.profile"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    /// Pixel heart: red above half, yellow at half or below, poisoned at 0 or below.
    private func heartIcon(current: Int, max: Int) -> some View {
        let fraction = max > 0 ? Double(current) / Double(max) : 0
        if current <= 0 { return PixelHeart(look: .poisoned) }
        return PixelHeart(look: .healthy(fraction > 0.5
            ? Color(red: 0.88, green: 0.13, blue: 0.15)
            : Color(red: 1.0, green: 0.8, blue: 0.1)))
    }

    private var healthCard: some View {
        let hp = health

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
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
            PixelBar(fraction: hp.max > 0 ? Double(hp.current) / Double(hp.max) : 0)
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

extension ProfileView {
    /// Streaks of 10+ days, as achievements.
    fileprivate func achievementsCard(_ streaks: [HabitStreak]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(tr("profile.achievements.title"))
                .font(.headline)
            ForEach(streaks) { streak in
                AchievementRow(streak: streak)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))
    }
}

/// "🏆 Біг · 24 дні поспіль, триває · рекорд 30 днів"
private struct AchievementRow: View {
    let streak: HabitStreak

    private var caption: String {
        let harmful = streak.habit.isHarmful
        guard streak.isOngoing else {
            return harmful ? tr("profile.achievements.harmfulRecord") : tr("profile.achievements.goodRecord")
        }
        var text = harmful ? tr("profile.achievements.harmfulOngoing") : tr("profile.achievements.goodOngoing")
        if streak.best > streak.current {
            text += " · " + tr("profile.achievements.recordSuffix", Streaks.daysText(streak.best))
        }
        return text
    }

    var body: some View {
        HStack(spacing: 12) {
            PixelTrophy(tier: streak.tier)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    HabitDot(colors: streak.habit.dotColors, size: 8)
                    Text(streak.habit.displayName)
                        .font(.subheadline.weight(.semibold))
                }
                Text(caption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(Streaks.daysText(streak.shown))
                .font(.headline)
                .fontDesign(.rounded)
                .monospacedDigit()
        }
    }
}

/// Latest value of a metric, plus how it compares with a week and a month
/// before. Weigh-ins are not daily, so "a week ago" is the entry closest to
/// that day within ±3 days, and "a month ago" within ±7 days.
private struct MetricSummary: View {
    let metric: Metric

    private var unitSuffix: String { metric.unit.isEmpty ? "" : " \(metric.displayUnit)" }

    var body: some View {
        let latest = metric.entries.max { $0.date < $1.date }

        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Circle()
                    .fill(Color.purple)
                    .frame(width: 8, height: 8)
                Text(metric.displayName)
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
            (.weekOfYear, 3, tr("profile.metric.weekAgo")),
            (.month, 7, tr("profile.metric.monthAgo")),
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
            return tr("profile.metric.same", label)
        }
        let amount = MetricEntry.format(abs(difference)) + unitSuffix
        return difference > 0
            ? tr("profile.metric.more", amount, label)
            : tr("profile.metric.less", amount, label)
    }

    private func dayLabel(_ date: Date) -> String {
        if DateHelpers.isToday(date) { return tr("common.today") }
        return date.formatted(.dateTime.day().month(.abbreviated).locale(AppLanguage.current.locale))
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
