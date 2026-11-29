import SwiftUI
import SwiftData
import UIKit

struct GearListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \GearItem.name) private var items: [GearItem]
    @AppStorage(Prefs.currencyKey) private var currency = Prefs.defaultCurrency
    @State private var search = ""
    @State private var showingAdd = false
    @State private var showingSettings = false

    private var filtered: [GearItem] {
        guard !search.isEmpty else { return items }
        return items.filter {
            $0.name.localizedCaseInsensitiveContains(search) ||
            $0.serial.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if items.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("Gear")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showingSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAdd = true } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add gear")
                }
            }
            .sheet(isPresented: $showingAdd) {
                NavigationStack { GearEditView(item: nil) }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
        }
    }

    private var list: some View {
        List {
            Section {
                LabeledContent("\(items.totalPieces) pieces", value: Money.format(items.totalValue, code: currency))
                    .font(.headline)
                NavigationLink {
                    CustomsListView(title: "All gear", items: items.sortedForList)
                } label: {
                    Label("Customs list for all gear", systemImage: "doc.text")
                }
            }
            ForEach(GearCategory.allCases) { category in
                let rows = filtered.filter { $0.category == category }
                if !rows.isEmpty {
                    Section(category.rawValue) {
                        ForEach(rows) { item in
                            NavigationLink {
                                GearEditView(item: item)
                            } label: {
                                GearRow(item: item, currency: currency)
                            }
                        }
                        .onDelete { offsets in
                            for index in offsets { context.delete(rows[index]) }
                        }
                    }
                }
            }
        }
        .searchable(text: $search, prompt: "Name or serial number")
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No gear yet", systemImage: "camera")
        } description: {
            Text("Add each piece with its serial number, value and a photo. Then build a customs list in one tap.")
        } actions: {
            Button("Add gear") { showingAdd = true }
                .buttonStyle(.borderedProminent)
            Button("Try it with sample gear") { SampleData.insert(into: context) }
        }
    }
}

struct GearRow: View {
    let item: GearItem
    let currency: String

    var body: some View {
        HStack(spacing: 12) {
            Thumbnail(data: item.photo, symbol: item.category.symbol)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.quantity > 1 ? "\(item.name) ×\(item.quantity)" : item.name)
                    .font(.body)
                if !item.serial.isEmpty {
                    Text("S/N \(item.serial)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            if let value = item.value {
                Text(Money.format(value * Double(max(1, item.quantity)), code: currency))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct Thumbnail: View {
    let data: Data?
    let symbol: String

    var body: some View {
        Group {
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: symbol)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 44, height: 44)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
