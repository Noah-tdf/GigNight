import Foundation

extension Date {
    var gnDay: String { formatted(.dateTime.day(.twoDigits)) }
    var gnMonth: String { formatted(.dateTime.month(.abbreviated)).uppercased() }
    var gnWeekday: String { formatted(.dateTime.weekday(.abbreviated)).uppercased() }
    var gnTime: String { formatted(date: .omitted, time: .shortened) }
    var gnShort: String { formatted(.dateTime.month(.abbreviated).day().year()) }
    var gnLong: String { formatted(.dateTime.weekday(.wide).month(.wide).day()) }
}

enum Money {
    static var code: String { Locale.current.currency?.identifier ?? "USD" }

    static func string(_ value: Double) -> String {
        let whole = value.rounded() == value
        return value.formatted(.currency(code: code).precision(.fractionLength(whole ? 0 : 2)))
    }

    static func compact(_ value: Double) -> String {
        value.formatted(.currency(code: code).precision(.fractionLength(0)))
    }
}

extension UUID {
    /// A seed that stays the same across launches (unlike `hashValue`).
    var stableSeed: Int {
        uuidString.unicodeScalars.reduce(5381) { ($0 &* 33) &+ Int($1.value) }
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: Int) {
        state = UInt64(bitPattern: Int64(seed)) &+ 0x9E37_79B9_7F4A_7C15
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
