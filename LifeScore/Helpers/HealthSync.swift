import Foundation
import HealthKit
import SwiftData

/// Reads weight and steps from Apple Health into LifeScore. Read-only: the
/// app never writes to Health, and the numbers never leave the phone.
///
/// - Weight: the latest weigh-in of each day goes into the "Вага" metric,
///   only on days that have no entry yet (manual entries win).
/// - Steps: on a day whose step total reaches the goal, the "Кроки" habit is
///   marked once (an existing mark is never changed or removed).
@MainActor
enum HealthSync {
    static let weightKey = "healthWeight"
    static let stepsKey = "healthSteps"
    static let stepGoalKey = "healthStepGoal"
    static let defaultStepGoal = 10_000

    private static let store = HKHealthStore()
    private static let weightType = HKQuantityType(.bodyMass)
    private static let stepsType = HKQuantityType(.stepCount)

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    private static var defaults: UserDefaults { .standard }
    static var weightEnabled: Bool { defaults.bool(forKey: weightKey) }
    static var stepsEnabled: Bool { defaults.bool(forKey: stepsKey) }
    static var stepGoal: Int {
        let goal = defaults.integer(forKey: stepGoalKey)
        return goal > 0 ? goal : defaultStepGoal
    }

    /// Shows the system Health sheet. iOS never tells an app whether reading
    /// was allowed, so this only reports that the sheet was answered.
    static func requestAccess() async -> Bool {
        guard isAvailable else { return false }
        do {
            try await store.requestAuthorization(toShare: [], read: [weightType, stepsType])
            return true
        } catch {
            return false
        }
    }

    /// Brings in the last `days` days (including today) for whatever is on.
    static func sync(context: ModelContext, days: Int = 7) async {
        guard isAvailable, weightEnabled || stepsEnabled else { return }
        let today = DateHelpers.startOfDay(Date())
        let start = DateHelpers.adding(.day, -(days - 1), to: today)
        let end = DateHelpers.adding(.day, 1, to: today)

        if weightEnabled, let metric = weightMetric(in: context) {
            await importWeight(into: metric, from: start, to: end, context: context)
        }
        if stepsEnabled, let habit = stepsHabit(in: context) {
            await markSteps(on: habit, from: start, to: end, context: context)
        }
        try? context.save()
    }

    // MARK: Targets

    /// The starting "Вага" / "Weight" metric, if the user kept it.
    static func weightMetric(in context: ModelContext) -> Metric? {
        let names = Set(DefaultContent.shared.metrics.flatMap { [$0.uk, $0.en] })
        return (try? context.fetch(FetchDescriptor<Metric>()))?.first { names.contains($0.name) }
    }

    /// The starting "Кроки" / "Steps" habit, if the user kept it.
    static func stepsHabit(in context: ModelContext) -> Habit? {
        let names: Set<String> = ["Кроки", "Steps"]
        return (try? context.fetch(FetchDescriptor<Habit>()))?.first { names.contains($0.name) }
    }

    // MARK: Weight

    private static func importWeight(into metric: Metric, from start: Date, to end: Date, context: ModelContext) async {
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: weightType, predicate: HKQuery.predicateForSamples(withStart: start, end: end))],
            sortDescriptors: [SortDescriptor(\.endDate, order: .forward)]
        )
        guard let samples = try? await descriptor.result(for: store) else { return }

        let unit: HKUnit = ["lb", "lbs", "фунт"].contains(metric.unit.lowercased()) ? .pound() : .gramUnit(with: .kilo)
        var latestByDay: [Date: Double] = [:]
        for sample in samples {   // oldest first, so later weigh-ins overwrite
            latestByDay[DateHelpers.startOfDay(sample.endDate)] = sample.quantity.doubleValue(for: unit)
        }
        let taken = Set(metric.entries.map { DateHelpers.startOfDay($0.date) })
        for (day, value) in latestByDay where !taken.contains(day) {
            context.insert(MetricEntry(date: day, value: (value * 100).rounded() / 100, metric: metric))
        }
    }

    // MARK: Steps

    private static func markSteps(on habit: Habit, from start: Date, to end: Date, context: ModelContext) async {
        let descriptor = HKStatisticsCollectionQueryDescriptor(
            predicate: .quantitySample(type: stepsType, predicate: HKQuery.predicateForSamples(withStart: start, end: end)),
            options: .cumulativeSum,
            anchorDate: start,
            intervalComponents: DateComponents(day: 1)
        )
        guard let collection = try? await descriptor.result(for: store) else { return }

        let goal = Double(stepGoal)
        let marked = Set(habit.completions.map { DateHelpers.startOfDay($0.date) })
        collection.enumerateStatistics(from: start, to: end) { statistics, _ in
            let steps = statistics.sumQuantity()?.doubleValue(for: .count()) ?? 0
            let day = DateHelpers.startOfDay(statistics.startDate)
            guard steps >= goal, !marked.contains(day), !DateHelpers.isFuture(day) else { return }
            context.insert(HabitCompletion(date: day, count: 1, habit: habit))
        }
    }
}
