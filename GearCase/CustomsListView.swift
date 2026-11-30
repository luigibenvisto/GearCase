import SwiftUI
import UIKit

/// Preview of the ATA carnet general list for a kit (or all gear), with PDF and spreadsheet export.
struct CustomsListView: View {
    let title: String
    let items: [GearItem]

    @AppStorage(Prefs.currencyKey) private var currency = Prefs.defaultCurrency
    @AppStorage(Prefs.holderNameKey) private var holderName = ""
    @State private var carnetNumber = ""
    @State private var shareFile: ShareFile?
    @State private var errorText: String?

    private var list: CustomsList {
        CustomsList(entries: items.map(\.customsEntry), currencyCode: currency)
    }

    var body: some View {
        let list = self.list
        Form {
            Section {
                TextField("Holder name", text: $holderName)
                    .textContentType(.name)
                TextField("Carnet number (optional)", text: $carnetNumber)
                    .autocorrectionDisabled()
            } header: {
                Text("On the list")
            }

            if !list.warnings.isEmpty {
                Section {
                    ForEach(list.warnings, id: \.self) { warning in
                        Label(warning, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                } header: {
                    Text("Check before you travel")
                } footer: {
                    Text("Customs can ask about any line. Fill these in from the Gear tab.")
                }
            }

            Section("\(list.lines.count) lines") {
                ForEach(list.lines, id: \.number) { line in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(line.number). \(line.description)")
                        Text(detail(for: line))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                LabeledContent("Total", value: "\(list.totalPieces) pieces, \(Weight.format(list.totalWeightKg)), \(Money.format(list.totalValue, code: currency))")
                    .font(.headline)
            }

            Section {
                Button {
                    share(pdf: true)
                } label: {
                    Label("Share PDF", systemImage: "doc.richtext")
                }
                Button {
                    share(pdf: false)
                } label: {
                    Label("Share spreadsheet (CSV)", systemImage: "tablecells")
                }
            } footer: {
                Text("Rows follow the ATA carnet general list: item number, description with serial number, number of pieces, weight, value and country of origin. Copy them into your carnet and check them before you travel.")
            }
            .disabled(list.lines.isEmpty)
        }
        .navigationTitle("Customs list")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $shareFile) { file in
            ActivityView(items: [file.url])
        }
        .alert("Could not make the file", isPresented: Binding(
            get: { errorText != nil },
            set: { if !$0 { errorText = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorText ?? "")
        }
    }

    private func detail(for line: CustomsLine) -> String {
        let pieces = line.pieces == 1 ? "1 piece" : "\(line.pieces) pieces"
        let weight = line.weightKg.map { Weight.format($0) } ?? "weight missing"
        let value = line.value.map { Money.format($0, code: currency) } ?? "value missing"
        let origin = line.origin.isEmpty ? "origin missing" : line.origin
        return "\(pieces), \(weight), \(value), \(origin)"
    }

    private func share(pdf: Bool) {
        let list = self.list
        let base = fileBaseName()
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(base)
            .appendingPathExtension(pdf ? "pdf" : "csv")
        do {
            let data: Data
            if pdf {
                data = CustomsPDF.make(list: list, title: title, holder: holderName, carnetNumber: carnetNumber)
            } else {
                // The byte order mark lets Excel read accented names correctly.
                data = Data(("\u{FEFF}" + list.csv()).utf8)
            }
            try data.write(to: url, options: .atomic)
            shareFile = ShareFile(url: url)
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func fileBaseName() -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: " _"))
        let cleaned = String(title.unicodeScalars.map { allowed.contains($0) ? Character($0) : " " })
            .trimmingCharacters(in: .whitespaces)
        return (cleaned.isEmpty ? "Gear" : cleaned) + " customs list"
    }
}

struct ShareFile: Identifiable {
    let url: URL
    var id: String { url.path }
}

struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
