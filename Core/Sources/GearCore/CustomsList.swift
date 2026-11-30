import Foundation

/// One piece of gear as it goes into a customs list.
/// Value and weight are per unit; the list multiplies them by quantity.
public struct CustomsEntry: Equatable {
    public var name: String
    public var serial: String
    public var quantity: Int
    public var unitValue: Double?
    public var unitWeightKg: Double?
    public var origin: String

    public init(name: String,
                serial: String = "",
                quantity: Int = 1,
                unitValue: Double? = nil,
                unitWeightKg: Double? = nil,
                origin: String = "") {
        self.name = name
        self.serial = serial
        self.quantity = quantity
        self.unitValue = unitValue
        self.unitWeightKg = unitWeightKg
        self.origin = origin
    }
}

/// One numbered row of an ATA carnet general list.
public struct CustomsLine: Equatable {
    public let number: Int
    public let description: String
    public let pieces: Int
    public let weightKg: Double?
    public let value: Double?
    public let origin: String
}

/// A customs list in ATA carnet general list order:
/// item number, description with serial number, pieces, weight, value, country of origin.
public struct CustomsList {
    public let lines: [CustomsLine]
    public let currencyCode: String

    public init(entries: [CustomsEntry], currencyCode: String) {
        self.currencyCode = currencyCode
        self.lines = entries.enumerated().map { index, entry in
            let pieces = max(1, entry.quantity)
            return CustomsLine(
                number: index + 1,
                description: CustomsList.describe(name: entry.name, serial: entry.serial),
                pieces: pieces,
                weightKg: entry.unitWeightKg.map { $0 * Double(pieces) },
                value: entry.unitValue.map { $0 * Double(pieces) },
                origin: entry.origin.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
    }

    public var totalPieces: Int { lines.reduce(0) { $0 + $1.pieces } }
    public var totalWeightKg: Double { lines.reduce(0) { $0 + ($1.weightKg ?? 0) } }
    public var totalValue: Double { lines.reduce(0) { $0 + ($1.value ?? 0) } }

    public var missingValue: Int { lines.filter { $0.value == nil }.count }
    public var missingWeight: Int { lines.filter { $0.weightKg == nil }.count }
    public var missingOrigin: Int { lines.filter { $0.origin.isEmpty }.count }

    /// Plain sentences for anything a customs officer may ask about.
    public var warnings: [String] {
        var result: [String] = []
        func add(_ count: Int, _ what: String) {
            guard count > 0 else { return }
            result.append(count == 1 ? "1 item has no \(what)." : "\(count) items have no \(what).")
        }
        add(missingValue, "value")
        add(missingWeight, "weight")
        add(missingOrigin, "country of origin")
        return result
    }

    /// "Sony FX6 body, S/N 5012345"
    public static func describe(name: String, serial: String) -> String {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanSerial = serial.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleanSerial.isEmpty ? cleanName : "\(cleanName), S/N \(cleanSerial)"
    }

    /// Spreadsheet text, one row per line plus a total row.
    /// Numbers always use a dot and two decimals so any spreadsheet can read them.
    public func csv() -> String {
        var rows: [[String]] = [[
            "Item No.",
            "Description of goods (with serial number)",
            "Number of pieces",
            "Weight (kg)",
            "Value (\(currencyCode))",
            "Country of origin",
        ]]
        for line in lines {
            rows.append([
                String(line.number),
                line.description,
                String(line.pieces),
                line.weightKg.map(CustomsList.decimal) ?? "",
                line.value.map(CustomsList.decimal) ?? "",
                line.origin,
            ])
        }
        rows.append(["", "Total", String(totalPieces),
                     CustomsList.decimal(totalWeightKg),
                     CustomsList.decimal(totalValue), ""])
        return rows.map { $0.map(CustomsList.escape).joined(separator: ",") }
            .joined(separator: "\r\n") + "\r\n"
    }

    public static func decimal(_ number: Double) -> String {
        String(format: "%.2f", number)
    }

    public static func escape(_ field: String) -> String {
        let needsQuotes = field.contains { $0 == "," || $0 == "\"" || $0 == "\n" || $0 == "\r" }
        guard needsQuotes else { return field }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}

/// Display formatting shared by the screens and the PDF.
public enum Money {
    public static func format(_ amount: Double, code: String, locale: Locale = .current) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        formatter.locale = locale
        return formatter.string(from: NSNumber(value: amount)) ?? "\(CustomsList.decimal(amount)) \(code)"
    }
}

public enum Weight {
    public static func format(_ kg: Double, locale: Locale = .current) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        formatter.locale = locale
        return (formatter.string(from: NSNumber(value: kg)) ?? CustomsList.decimal(kg)) + " kg"
    }
}
