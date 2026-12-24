import Foundation
import SwiftData

extension SchemaV2 {
    /// The value of a metric on one day.
    @Model
    final class MetricEntry {
        var date: Date
        var value: Double
        var metric: Metric?

        /// "72,5", "73": up to two decimals, no thousands separator.
        static func format(_ value: Double) -> String {
            value.formatted(.number.precision(.fractionLength(0 ... 2)).grouping(.never).locale(AppLanguage.current.locale))
        }

        init(date: Date, value: Double, metric: Metric? = nil) {
            self.date = date
            self.value = value
            self.metric = metric
        }
    }
}
