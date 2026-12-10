import Foundation

/// Tokens overlapping the same live window as the speed dial, before division by its duration.
public struct OrbModelKey: Hashable, Sendable {
    public let host: String
    public let source: SourceKind
    public let model: String

    public init(host: String, source: SourceKind, model: String?) {
        self.host = host
        self.source = source
        self.model = model?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    /// An empty name represents an unattributed contribution and must not be assigned to another model.
    public static func ranked(_ tokens: [Self: Rate], sources: SourceSet?, hosts: Set<String>?, metric: SpeedMetric) -> [String] {
        var totals: [String: Double] = [:]
        for (key, rate) in tokens where sources?.contains(key.source) != false && hosts?.contains(key.host) != false {
            let value = rate.value(for: metric)
            if value.isFinite && value > 0 { totals[key.model, default: 0] += value }
        }
        return totals.keys.sorted { totals[$0]! == totals[$1]! ? $0 < $1 : totals[$0]! > totals[$1]! }
    }

    public static func caption(_ models: [String], unknown: String) -> String? {
        guard let first = models.first else { return nil }
        let limit = models.count > 1 ? 13 : 19
        var name = first.isEmpty ? unknown : first
        // Antigravity appends a reasoning level to some display names. Keep the model itself legible.
        if name.count > limit, let suffix = [" (low)", " (medium)", " (high)", " (minimal)", " (max)"].first(where: { name.lowercased().hasSuffix($0) }) {
            name.removeLast(suffix.count)
        }
        let compact = name.count <= limit ? name : String(name.prefix(limit - 6)) + "…" + String(name.suffix(5))
        return models.count == 1 ? compact : "Σ " + compact + " +" + String(models.count - 1)
    }
}
