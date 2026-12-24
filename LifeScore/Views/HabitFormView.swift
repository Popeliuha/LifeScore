import SwiftUI
import SwiftData

struct HabitFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Habit.displayOrder) private var allHabits: [Habit]

    var habit: Habit?

    @State private var name = ""
    @State private var score = 1
    @State private var stats: Set<Stat> = []
    @State private var affectsHP = false

    private var isEditing: Bool { habit != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section(tr("Звичка")) {
                    TextField(tr("Назва"), text: $name)
                    Stepper(value: $score, in: -20 ... 20) {
                        Text(tr("Бал: %lld", score))
                    }
                }

                Section {
                    Toggle(isOn: $affectsHP) {
                        Label {
                            Text(tr("Впливає на HP"))
                        } icon: {
                            Image(systemName: score < 0 ? "heart.slash.fill" : "heart.fill")
                                .foregroundStyle(score < 0 ? Color.lifeRed : Color.lifeGreen)
                        }
                    }
                } footer: {
                    Text(tr("Бал звички додається до здоров'я (HP)."))
                }

                Section {
                    ForEach(Stat.allCases) { stat in
                        Button {
                            if stats.contains(stat) { stats.remove(stat) } else { stats.insert(stat) }
                        } label: {
                            HStack {
                                StatChip(stat: stat, isSelected: stats.contains(stat))
                                Spacer()
                                if stats.contains(stat) {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(stat.color)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    Text(tr("Характеристики"))
                } footer: {
                    Text(tr("Бал звички додається до кожної вибраної характеристики."))
                }

                Section(tr("Попередній перегляд")) {
                    HStack {
                        Text(name.isEmpty ? tr("Назва") : name)
                        Spacer()
                        Circle()
                            .fill(score < 0 ? Color.lifeRed : Color.lifeGreen)
                            .frame(width: 14, height: 14)
                    }
                }
            }
            .navigationTitle(isEditing ? tr("Редагування") : tr("Нова звичка"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(tr("Скасувати")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("Зберегти"), action: save)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let habit {
                    name = habit.displayName
                    score = habit.score
                    stats = Set(habit.stats)
                    affectsHP = habit.affectsHP
                }
            }
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if let habit {
            habit.name = trimmed
            habit.score = score
            habit.stats = Stat.allCases.filter(stats.contains)
            habit.affectsHP = affectsHP
        } else {
            let order = (allHabits.map(\.displayOrder).max() ?? -1) + 1
            modelContext.insert(Habit(
                name: trimmed,
                score: score,
                displayOrder: order,
                stats: Stat.allCases.filter(stats.contains),
                affectsHP: affectsHP
            ))
        }
        try? modelContext.save()
        dismiss()
    }
}