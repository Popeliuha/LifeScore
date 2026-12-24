import Foundation
import SwiftData

extension SchemaV2 {
    /// A number tracked once a day (body weight, sleep hours…) that does not
    /// count towards the life score.
    @Model
    final class Metric {
        var name: String
        var unit: String
        var displayOrder: Int

        @Relationship(deleteRule: .cascade, inverse: \MetricEntry.metric)
        var entries: [MetricEntry] = []

        init(name: String, unit: String = "", displayOrder: Int = 0) {
            self.name = name
            self.unit = unit
            self.displayOrder = displayOrder
        }
    }
}
