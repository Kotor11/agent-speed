using System.Globalization;

namespace AgentSpeed.Core.Engine;

/// <summary>Tokens in the dial's live window, grouped before division by the common window length.</summary>
public readonly record struct OrbModelKey(string Host, SourceKind Source, string Model)
{
    private static readonly string[] ReasoningSuffixes = [" (low)", " (medium)", " (high)", " (minimal)", " (max)"];

    public static string[] Ranked(IReadOnlyDictionary<OrbModelKey, Rate> tokens, SourceSet? sources, IReadOnlySet<string>? hosts, SpeedMetric metric)
    {
        var totals = new Dictionary<string, double>(StringComparer.Ordinal);
        foreach (var (key, rate) in tokens)
        {
            if (sources?.Contains(key.Source) == false || hosts?.Contains(key.Host) == false) continue;
            var value = rate.ValueFor(metric);
            if (double.IsFinite(value) && value > 0) totals[key.Model] = totals.GetValueOrDefault(key.Model) + value;
        }
        return totals.OrderByDescending(pair => pair.Value).ThenBy(pair => pair.Key, StringComparer.Ordinal).Select(pair => pair.Key).ToArray();
    }

    public static string? Caption(IReadOnlyList<string> models, string unknown)
    {
        if (models.Count == 0) return null;
        var name = models[0].Length == 0 ? unknown : models[0];
        var limit = models.Count > 1 ? 13 : 19;
        if (name.Length > limit)
        {
            foreach (var suffix in ReasoningSuffixes)
            {
                if (!name.EndsWith(suffix, StringComparison.OrdinalIgnoreCase)) continue;
                name = name[..^suffix.Length];
                break;
            }
            var indices = StringInfo.ParseCombiningCharacters(name);
            if (indices.Length > limit) name = name[..indices[limit - 6]] + "…" + name[indices[^5]..];
        }
        return models.Count == 1 ? name : $"Σ {name} +{models.Count - 1}";
    }
}
