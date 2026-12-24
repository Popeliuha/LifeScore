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
    @State private var editMode: EditMode = .inactive

    /// Shown inside the Settings navigation stack.
    var body: some View {
        Group {
                if habits.isEmpty && metrics.isEmpty {
                    ContentUnavailableView(
                        tr("common.noHabits"),
                        systemImage: "list.bullet",
                        description: Text(tr("habits.addFirst"))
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
                                Text(tr("habits.metrics"))
                            } footer: {
                                Text(tr("habits.metricsFooter"))
                            }
                        }
                    }
                }
            }
            .environment(\.editMode, $editMode)
            #if DEBUG
            // -habitsEditing YES opens the list in edit mode, for screenshots.
            .onAppear {
                if UserDefaults.standard.bool(forKey: "habitsEditing") { editMode = .active }
            }
            #endif
            .navigationTitle(tr("habits.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack {
                        // Not EditButton: its title follows the iPhone's language, not the app's.
                        Button(editMode.isEditing ? tr("common.done") : tr("common.edit")) {
                            withAnimation { editMode = editMode.isEditing ? .inactive : .active }
                        }
                        Menu {
                            Button(tr("habits.habit"), systemImage: "checkmark.circle") {
                                showingAddHabit = true
                            }
                            Button(tr("habits.metric"), systemImage: "number") {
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
            // Name, chips and heart wrap onto the next line as whole pieces
            // instead of squeezing the name into a hyphenated column.
            // The heart travels with the last piece so it never sits alone.
            FlowLayout(spacing: 8, lineSpacing: 6) {
                let stats = habit.stats
                if stats.isEmpty {
                    HStack(spacing: 8) { Text(habit.displayName); heart }
                } else {
                    Text(habit.displayName)
                    ForEach(stats.dropLast()) { stat in
                        StatChip(stat: stat, isCompact: true)
                    }
                    HStack(spacing: 8) {
                        StatChip(stat: stats[stats.count - 1], isCompact: true)
                        heart
                    }
                }
            }
            .padding(.vertical, 2)
            Spacer(minLength: 8)
            Text(habit.score >= 0 ? "+\(habit.score)" : "\(habit.score)")
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    @ViewBuilder private var heart: some View {
        if habit.affectsHP {
            Image(systemName: habit.isHarmful ? "heart.slash.fill" : "heart.fill")
                .font(.caption)
                .foregroundStyle(habit.isHarmful ? Color.lifeRed : Color.lifeGreen)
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
            Text(metric.displayName)
            Spacer()
            Text(metric.displayUnit)
                .foregroundStyle(.secondary)
        }
    }
}
