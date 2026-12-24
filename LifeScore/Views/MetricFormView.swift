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
                    TextField(tr("common.name"), text: $name)
                    TextField(tr("metricForm.unit"), text: $unit)
                } header: {
                    Text(tr("habits.metric"))
                } footer: {
                    Text(tr("metricForm.footer"))
                }
            }
            .navigationTitle(isEditing ? tr("common.editing") : tr("metricForm.newTitle"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(tr("common.cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("common.save"), action: save)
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
