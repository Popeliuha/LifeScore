import SwiftUI
import SwiftData

struct MetricFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Metric.displayOrder) private var allMetrics: [Metric]

    var metric: Metric?

    @State private var name = ""
    @State private var unit = ""

    private var isEditing: Bool { metric != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(tr("Назва"), text: $name)
                    TextField(tr("Одиниця (кг, год…)"), text: $unit)
                } header: {
                    Text(tr("Показник"))
                } footer: {
                    Text(tr("Одне число на день. На бал не впливає."))
                }
            }
            .navigationTitle(isEditing ? tr("Редагування") : tr("Новий показник"))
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
                if let metric {
                    name = metric.displayName
                    unit = metric.displayUnit
                }
            }
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedUnit = unit.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        if let metric {
            metric.name = trimmedName
            metric.unit = trimmedUnit
        } else {
            let order = (allMetrics.map(\.displayOrder).max() ?? -1) + 1
            modelContext.insert(Metric(name: trimmedName, unit: trimmedUnit, displayOrder: order))
        }
        try? modelContext.save()
        dismiss()
    }
}
