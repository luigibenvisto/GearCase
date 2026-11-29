import Foundation
import SwiftData

enum GearCategory: String, CaseIterable, Identifiable {
    case camera = "Camera"
    case lens = "Lens"
    case monitor = "Monitor"
    case lighting = "Lighting"
    case grip = "Grip"
    case audio = "Audio"
    case power = "Power"
    case media = "Media"
    case support = "Support"
    case other = "Other"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .camera: return "camera"
        case .lens: return "camera.aperture"
        case .monitor: return "display"
        case .lighting: return "lightbulb"
        case .grip: return "wrench.and.screwdriver"
        case .audio: return "mic"
        case .power: return "battery.100"
        case .media: return "sdcard"
        case .support: return "camera.on.rectangle"
        case .other: return "shippingbox"
        }
    }
}

@Model
final class GearItem {
    var name: String = ""
    var categoryRaw: String = GearCategory.other.rawValue
    var serial: String = ""
    var quantity: Int = 1
    /// Value of one unit, in the currency chosen in Settings.
    var value: Double?
    /// Weight of one unit in kilograms (carnets use kilograms).
    var weightKg: Double?
    var origin: String = ""
    var notes: String = ""
    @Attribute(.externalStorage) var photo: Data?
    var createdAt: Date = Date()
    var kits: [Kit] = []

    init(name: String,
         category: GearCategory = .other,
         serial: String = "",
         quantity: Int = 1,
         value: Double? = nil,
         weightKg: Double? = nil,
         origin: String = "",
         notes: String = "",
         photo: Data? = nil) {
        self.name = name
        self.categoryRaw = category.rawValue
        self.serial = serial
        self.quantity = quantity
        self.value = value
        self.weightKg = weightKg
        self.origin = origin
        self.notes = notes
        self.photo = photo
    }

    var category: GearCategory {
        GearCategory(rawValue: categoryRaw) ?? .other
    }

    var customsEntry: CustomsEntry {
        CustomsEntry(name: name, serial: serial, quantity: quantity,
                     unitValue: value, unitWeightKg: weightKg, origin: origin)
    }
}

@Model
final class Kit {
    var name: String = ""
    var createdAt: Date = Date()
    @Relationship(deleteRule: .nullify, inverse: \GearItem.kits)
    var items: [GearItem] = []

    init(name: String) {
        self.name = name
    }

    func contains(_ item: GearItem) -> Bool {
        items.contains { $0.persistentModelID == item.persistentModelID }
    }

    func toggle(_ item: GearItem) {
        if contains(item) {
            items.removeAll { $0.persistentModelID == item.persistentModelID }
        } else {
            items.append(item)
        }
    }
}

extension Array where Element == GearItem {
    var totalPieces: Int { reduce(0) { $0 + Swift.max(1, $1.quantity) } }
    var totalValue: Double { reduce(0) { $0 + ($1.value ?? 0) * Double(Swift.max(1, $1.quantity)) } }
    var totalWeightKg: Double { reduce(0) { $0 + ($1.weightKg ?? 0) * Double(Swift.max(1, $1.quantity)) } }

    /// Category order first, then name: the order used on screen and on customs lists.
    var sortedForList: [GearItem] {
        let order = Dictionary(uniqueKeysWithValues: GearCategory.allCases.enumerated().map { ($0.element, $0.offset) })
        return sorted {
            let a = order[$0.category] ?? 0, b = order[$1.category] ?? 0
            if a != b { return a < b }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }
}

enum Prefs {
    static let currencyKey = "currency"
    static let holderNameKey = "holderName"
    static let defaultCurrency: String = Locale.current.currency?.identifier == "EUR" ? "EUR" : "USD"
}
