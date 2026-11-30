import SwiftUI
import SwiftData

struct KitListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Kit.name) private var kits: [Kit]
    @AppStorage(Prefs.currencyKey) private var currency = Prefs.defaultCurrency
    @State private var showingNew = false
    @State private var newName = ""

    var body: some View {
        NavigationStack {
            List {
                ForEach(kits) { kit in
                    NavigationLink {
                        KitDetailView(kit: kit)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(kit.name).font(.headline)
                            Text("\(kit.items.totalPieces) pieces, \(Money.format(kit.items.totalValue, code: currency))")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete { offsets in
                    for index in offsets { context.delete(kits[index]) }
                }
            }
            .overlay {
                if kits.isEmpty {
                    ContentUnavailableView {
                        Label("No kits yet", systemImage: "shippingbox")
                    } description: {
                        Text("Group gear into cases or packages, like an A camera package or a lighting case. Deleting a kit never deletes the gear.")
                    } actions: {
                        Button("New kit") { showingNew = true }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            .navigationTitle("Kits")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingNew = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel("New kit")
                }
            }
            .alert("New kit", isPresented: $showingNew) {
                TextField("Name, for example A camera", text: $newName)
                Button("Create") {
                    let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !name.isEmpty { context.insert(Kit(name: name)) }
                    newName = ""
                }
                Button("Cancel", role: .cancel) { newName = "" }
            }
        }
    }
}

struct KitDetailView: View {
    @Bindable var kit: Kit
    @AppStorage(Prefs.currencyKey) private var currency = Prefs.defaultCurrency
    @State private var showingPicker = false
    @State private var showingRename = false
    @State private var newName = ""

    private var items: [GearItem] { kit.items.sortedForList }

    var body: some View {
        List {
            Section {
                LabeledContent("Pieces", value: "\(kit.items.totalPieces)")
                LabeledContent("Value", value: Money.format(kit.items.totalValue, code: currency))
                LabeledContent("Weight", value: Weight.format(kit.items.totalWeightKg))
                NavigationLink {
                    CustomsListView(title: kit.name, items: items)
                } label: {
                    Label("Customs list", systemImage: "doc.text")
                }
                .disabled(kit.items.isEmpty)
            }

            Section("Gear in this kit") {
                ForEach(items) { item in
                    GearRow(item: item, currency: currency)
                }
                .onDelete { offsets in
                    let current = items
                    for index in offsets { kit.toggle(current[index]) }
                }
                Button {
                    showingPicker = true
                } label: {
                    Label("Add or remove gear", systemImage: "plus.circle")
                }
            }
        }
        .navigationTitle(kit.name)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Rename") {
                    newName = kit.name
                    showingRename = true
                }
            }
        }
        .alert("Rename kit", isPresented: $showingRename) {
            TextField("Name", text: $newName)
            Button("Save") {
                let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                if !name.isEmpty { kit.name = name }
            }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(isPresented: $showingPicker) {
            KitGearPicker(kit: kit)
        }
    }
}

/// Tick the gear that goes in a kit. One piece of gear can be in several kits.
struct KitGearPicker: View {
    @Bindable var kit: Kit
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \GearItem.name) private var allItems: [GearItem]
    @AppStorage(Prefs.currencyKey) private var currency = Prefs.defaultCurrency

    var body: some View {
        NavigationStack {
            List {
                ForEach(allItems.sortedForList) { item in
                    Button {
                        kit.toggle(item)
                    } label: {
                        HStack {
                            GearRow(item: item, currency: currency)
                            Image(systemName: kit.contains(item) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(kit.contains(item) ? Color.accentColor : Color.secondary)
                                .imageScale(.large)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .overlay {
                if allItems.isEmpty {
                    ContentUnavailableView("No gear yet", systemImage: "camera",
                                           description: Text("Add gear in the Gear tab first."))
                }
            }
            .navigationTitle("Gear in \(kit.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
