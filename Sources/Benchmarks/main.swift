import Dispatch // DispatchTime; Foundation does not re-export Dispatch on Linux.
import Foundation
import Strata

// MARK: - Benchmark Harness

/// Runs `body` for `iterations` and returns the median time per iteration in nanoseconds.
func benchmark(
    _ label: String,
    iterations: Int = 100_000,
    warmup: Int = 1_000,
    _ body: () -> Void
) -> Double {
    // Warmup
    for _ in 0..<warmup { body() }

    // Collect samples (multiple runs to get a stable median)
    let sampleCount = 5
    var samples: [Double] = []

    for _ in 0..<sampleCount {
        let start = DispatchTime.now()
        for _ in 0..<iterations { body() }
        let end = DispatchTime.now()
        let nanos = Double(end.uptimeNanoseconds - start.uptimeNanoseconds)
        samples.append(nanos / Double(iterations))
    }

    samples.sort()
    let median = samples[sampleCount / 2]
    return median
}

func formatNanos(_ ns: Double) -> String {
    if ns >= 1_000_000 {
        return String(format: "%.2f ms", ns / 1_000_000)
    } else if ns >= 1_000 {
        return String(format: "%.2f µs", ns / 1_000)
    } else {
        return String(format: "%.0f ns", ns)
    }
}

func line(_ char: String = "-", _ count: Int = 70) -> String {
    String(repeating: char, count: count)
}

// MARK: - Test Inputs

let testStrings = [
    "2024-01-15T08:30:00Z",
    "2024-06-15T14:30:00.123456789Z",
    "2024-12-31T23:59:59-08:00",
    "2024-03-15T09:26:53+05:30",
    "2000-02-29T12:00:00.5Z",
    "1970-01-01T00:00:00Z",
    "2024-01-15T08:30:00.001Z",
    "2024-07-04T00:00:00-05:00",
]

let iterations = 100_000

// MARK: - DateFormatter Setup

func setupDateFormatter() -> DateFormatter {
    let df = DateFormatter()
    df.locale = Locale(identifier: "en_US_POSIX")
    df.timeZone = TimeZone(secondsFromGMT: 0)
    df.dateFormat = "yyyy-MM-dd'T'HH:mm:ssXXXXX"
    return df
}

func setupDateFormatterWithFrac() -> DateFormatter {
    let df = DateFormatter()
    df.locale = Locale(identifier: "en_US_POSIX")
    df.timeZone = TimeZone(secondsFromGMT: 0)
    df.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSSSSSSSXXXXX"
    return df
}

// MARK: - Run Benchmarks

print(line("="))
print("RFC 3339 Parsing Benchmark")
print(line("="))
print("Iterations per sample: \(iterations) | Samples: 5 (median reported)")
print("Inputs: \(testStrings.count) date-time strings")
print(line())
print()

// --- RFC3339Parser (ours) ---
let ourTime = benchmark("DateTimeOffset (ours)", iterations: iterations) {
    for s in testStrings {
        _ = try? DateTimeOffset(s)
    }
}
print("DateTimeOffset (ours)            : \(formatNanos(ourTime))/iter")

// --- DateFormatter (no frac) ---
let dfNoFrac = setupDateFormatter()
let dfNoFracTime = benchmark("DateFormatter (no frac)", iterations: iterations) {
    for s in testStrings {
        _ = dfNoFrac.date(from: s)
    }
}
print("DateFormatter (no frac)          : \(formatNanos(dfNoFracTime))/iter")

// --- DateFormatter (with frac) ---
let dfWithFrac = setupDateFormatterWithFrac()
let dfWithFracTime = benchmark("DateFormatter (with frac)", iterations: iterations) {
    for s in testStrings {
        _ = dfWithFrac.date(from: s)
    }
}
print("DateFormatter (with frac)        : \(formatNanos(dfWithFracTime))/iter")

// --- DateFormatter (try both) ---
let dfBothTime = benchmark("DateFormatter (try both)", iterations: iterations) {
    for s in testStrings {
        if dfWithFrac.date(from: s) == nil {
            _ = dfNoFrac.date(from: s)
        }
    }
}
print("DateFormatter (try both)         : \(formatNanos(dfBothTime))/iter")

// --- Summary (DateFormatter) ---
print()
print(line())
print("Speedup vs DateFormatter (try both)      : \(String(format: "%.1fx", dfBothTime / ourTime))")

// --- ISO8601FormatStyle (requires macOS 12+ / iOS 15+) ---
if #available(macOS 12, iOS 15, tvOS 15, watchOS 8, *) {
    print()
    print(line("="))
    print("ISO8601FormatStyle Parsing Benchmark")
    print(line("="))
    print()

    let iso8601NoFrac = Date.ISO8601FormatStyle(timeZone: TimeZone(secondsFromGMT: 0)!)
        .year().month().day()
        .dateSeparator(.dash)
        .dateTimeSeparator(.standard)
        .timeSeparator(.colon)
        .timeZoneSeparator(.colon)
        .time(includingFractionalSeconds: false)

    let iso8601WithFrac = Date.ISO8601FormatStyle(timeZone: TimeZone(secondsFromGMT: 0)!)
        .year().month().day()
        .dateSeparator(.dash)
        .dateTimeSeparator(.standard)
        .timeSeparator(.colon)
        .timeZoneSeparator(.colon)
        .time(includingFractionalSeconds: true)

    let isoNoFracTime = benchmark("ISO8601FormatStyle (no frac)", iterations: iterations) {
        for s in testStrings {
            _ = try? iso8601NoFrac.parse(s)
        }
    }
    print("ISO8601FormatStyle (no frac)     : \(formatNanos(isoNoFracTime))/iter")

    let isoWithFracTime = benchmark("ISO8601FormatStyle (with frac)", iterations: iterations) {
        for s in testStrings {
            _ = try? iso8601WithFrac.parse(s)
        }
    }
    print("ISO8601FormatStyle (with frac)   : \(formatNanos(isoWithFracTime))/iter")

    let isoBothTime = benchmark("ISO8601FormatStyle (try both)", iterations: iterations) {
        for s in testStrings {
            if (try? iso8601WithFrac.parse(s)) == nil {
                _ = try? iso8601NoFrac.parse(s)
            }
        }
    }
    print("ISO8601FormatStyle (try both)    : \(formatNanos(isoBothTime))/iter")

    print()
    print(line())
    print("Speedup vs ISO8601FormatStyle (try both)  : \(String(format: "%.1fx", isoBothTime / ourTime))")

    // MARK: - Formatting Benchmark (ISO8601FormatStyle)

    print()
    print(line("="))
    print("RFC 3339 Formatting Benchmark")
    print(line("="))
    print()

    let ourDateTimes = testStrings.compactMap { try? DateTimeOffset($0) }
    let foundationDates = ourDateTimes.map { $0.foundationDate }

    let ourFmtTime = benchmark("DateTimeOffset.description (ours)", iterations: iterations) {
        for dt in ourDateTimes {
            _ = dt.description
        }
    }
    print("DateTimeOffset.description       : \(formatNanos(ourFmtTime))/iter")

    let dfFmtTime = benchmark("DateFormatter.string(from:)", iterations: iterations) {
        for d in foundationDates {
            _ = dfWithFrac.string(from: d)
        }
    }
    print("DateFormatter.string(from:)      : \(formatNanos(dfFmtTime))/iter")

    let isoFmtTime = benchmark("Date.formatted(iso8601)", iterations: iterations) {
        for d in foundationDates {
            _ = d.formatted(iso8601WithFrac)
        }
    }
    print("Date.formatted(iso8601)          : \(formatNanos(isoFmtTime))/iter")

    print()
    print(line())
    print("Formatting speedup vs DateFormatter      : \(String(format: "%.1fx", dfFmtTime / ourFmtTime))")
    print("Formatting speedup vs ISO8601FormatStyle  : \(String(format: "%.1fx", isoFmtTime / ourFmtTime))")
    print(line("="))
} else {
    print()
    print("(ISO8601FormatStyle benchmarks skipped — requires macOS 12+ / iOS 15+)")

    // Formatting benchmark without ISO8601FormatStyle
    print()
    print(line("="))
    print("RFC 3339 Formatting Benchmark")
    print(line("="))
    print()

    let ourDateTimes = testStrings.compactMap { try? DateTimeOffset($0) }
    let foundationDates = ourDateTimes.map { $0.foundationDate }

    let ourFmtTime = benchmark("DateTimeOffset.description (ours)", iterations: iterations) {
        for dt in ourDateTimes {
            _ = dt.description
        }
    }
    print("DateTimeOffset.description       : \(formatNanos(ourFmtTime))/iter")

    let dfFmtTime = benchmark("DateFormatter.string(from:)", iterations: iterations) {
        for d in foundationDates {
            _ = dfWithFrac.string(from: d)
        }
    }
    print("DateFormatter.string(from:)      : \(formatNanos(dfFmtTime))/iter")

    print()
    print(line())
    print("Formatting speedup vs DateFormatter      : \(String(format: "%.1fx", dfFmtTime / ourFmtTime))")
    print(line("="))
}
