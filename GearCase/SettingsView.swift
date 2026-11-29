import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Prefs.currencyKey) private var currency = Prefs.defaultCurrency
    @AppStorage(Prefs.holderNameKey) private var holderName = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Currency", selection: $currency) {
                        Text("US dollar (USD)").tag("USD")
                        Text("Euro (EUR)").tag("EUR")
                    }
                } footer: {
                    Text("Changing this changes the label only. Values are not converted.")
                }

                Section {
                    TextField("Your name", text: $holderName)
                        .textContentType(.name)
                } header: {
                    Text("Name on customs lists")
                }

                Section {
                    Text("Weights are in kilograms, as carnets require.")
                    Text("Your gear stays on this iPhone. There is no account and nothing is sent anywhere.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

/// A small made up kit so the app can be tried in a few seconds.
enum SampleData {
    static func insert(into context: ModelContext) {
        let items = [
            GearItem(name: "Sony FX6 body", category: .camera, serial: "5012345",
                     value: 5998, weightKg: 0.89, origin: "Japan"),
            GearItem(name: "Sony 24-70mm f/2.8 GM II", category: .lens, serial: "1834567",
                     value: 2298, weightKg: 0.70, origin: "Japan"),
            GearItem(name: "SmallHD Cine 7 monitor", category: .monitor, serial: "C7-002481",
                     value: 1999, weightKg: 0.65, origin: "United States"),
            GearItem(name: "V-mount battery 150Wh", category: .power, quantity: 4,
                     value: 329, weightKg: 1.0, origin: "China"),
            GearItem(name: "Aputure 600d Pro", category: .lighting, serial: "6D2207114",
                     value: 1890, weightKg: 9.5, origin: "China"),
            GearItem(name: "Sennheiser MKH 416", category: .audio, serial: "3021455",
                     value: 999, weightKg: 0.17, origin: "Germany"),
        ]
        items.forEach { context.insert($0) }

        let kit = Kit(name: "A camera (sample)")
        context.insert(kit)
        kit.items = Array(items.prefix(4))
    }
}
