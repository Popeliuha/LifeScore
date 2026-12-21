import SwiftUI
import SwiftData

struct HabitListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Habit.displayOrder) private var habits: [Habit]
    @Query(sort: \Metric.displayOrder) private var metrics: [Metric]

    @State private var showingAddHabit = false
    @State private var showingAddMetric = false
    @State private var editingHabit: Habit?
    @State private var editingMetric: Metric?

    /// Shown inside the Settings navigation stack.
    var body: some View {
        Group {
                if habits.isEmpty && metrics.isEmpty {
                    ContentUnavailableView(
                        "Немає звичок",
                        systemImage: "list.bullet",
                        description: Text("Додай першу звичку")
                    )
                } else {
                    List {
                        if !habits.isEmpty {
                            Section {
                                ForEach(habits) { habit in
                                    Button {
                                        editingHabit = habit
                                    } label: {
                                        HabitRow(habit: habit)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .onDelete(perform: deleteHabits)
                                .onMove(perform: moveHabits)
                            }
                        }

                        if !metrics.isEmpty {
                            Section {
                                ForEach(metrics) { metric in
                                    Button {
                                        editingMetric = metric
                                    } label: {
                                        MetricRow(metric: metric)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .onDelete(perform: deleteMetrics)
                                .onMove(perform: moveMetrics)
                            } header: {
                                Text("Показники")
                            } footer: {
                                Text("Не впливають на бал")
                            }
                        }
                    }
                }
            }
            .navigationTitle("Звички та показники")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack {
                        EditButton()
                        Menu {
                            Button("Звичка", systemImage: "checkmark.circle") {
                                showingAddHabit = true
                            }
                            Button("Показник", systemImage: "number") {
                                showingAddMetric = true
                            }
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                }
            }
            .sheet(isPresented: $showingAddHabit) {
                HabitFormView(habit: nil)
            }
            .sheet(isPresented: $showingAddMetric) {
                MetricFormView(metric: nil)
            }
            .sheet(item: $editingHabit) { habit in
                HabitFormView(habit: habit)
            }
            .sheet(item: $editingMetric) { metric in
                MetricFormView(metric: metric)
            }
    }

    private func deleteHabits(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(habits[index])
        }
        try? modelContext.save()
    }

    private func moveHabits(from source: IndexSet, to destination: Int) {
        var ordered = habits
        ordered.move(fromOffsets: source, toOffset: destination)
        for (index, habit) in ordered.enumerated() {
            habit.displayOrder = index
        }
        try? modelContext.save()
    }

    private func deleteMetrics(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(metrics[index])
        }
        try? modelContext.save()
    }

    private func moveMetrics(from source: IndexSet, to destination: Int) {
        var ordered = metrics
        ordered.move(fromOffsets: source, toOffset: destination)
        for (index, metric) in ordered.enumerated() {
            metric.displayOrder = index
        }
        try? modelContext.save()
    }
}

private struct HabitRow: View {
    let habit: Habit

    var body: some View {
        HStack {
            Circle()
                .fill(habit.isHarmful ? Color.lifeRed : Color.lifeGreen)
                .frame(width: 10, height: 10)
            Text(habit.name)
            ForEach(habit.stats) { stat in
                StatChip(stat: stat, isCompact: true)
            }
            if habit.affectsHP {
                Image(systemName: habit.isHarmful ? "heart.slash.fill" : "heart.fill")
                    .font(.caption)
                    .foregroundStyle(habit.isHarmful ? Color.lifeRed : Color.lifeGreen)
            }
            Spacer()
            Text(habit.score >= 0 ? "+\(habit.score)" : "\(habit.score)")
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }
}

private struct MetricRow: View {
    let metric: Metric

    var body: some View {
        HStack {
            Circle()
                .fill(Color.purple)
                .frame(width: 10, height: 10)
            Text(metric.name)
            Spacer()
            Text(metric.unit)
                .foregroundStyle(.secondary)
        }
    }
}
