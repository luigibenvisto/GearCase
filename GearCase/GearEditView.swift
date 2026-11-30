import SwiftUI
import SwiftData
import PhotosUI
import UIKit

/// Add a new piece of gear (item is nil) or edit one.
/// Changes are kept in drafts until Save, so Cancel never changes anything.
struct GearEditView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Prefs.currencyKey) private var currency = Prefs.defaultCurrency

    let item: GearItem?

    @State private var name = ""
    @State private var category: GearCategory = .camera
    @State private var serial = ""
    @State private var quantity = 1
    @State private var value: Double?
    @State private var weightKg: Double?
    @State private var origin = ""
    @State private var notes = ""
    @State private var photo: Data?
    @State private var loaded = false

    @State private var pickerItem: PhotosPickerItem?
    @State private var showingCamera = false
    @State private var confirmingDelete = false

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Form {
            photoSection

            Section("Item") {
                TextField("Name, for example Sony FX6 body", text: $name)
                Picker("Category", selection: $category) {
                    ForEach(GearCategory.allCases) { category in
                        Label(category.rawValue, systemImage: category.symbol).tag(category)
                    }
                }
                TextField("Serial number", text: $serial)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                Stepper("Quantity: \(quantity)", value: $quantity, in: 1...999)
            }

            Section {
                HStack {
                    Text("Value each")
                    Spacer()
                    TextField("0", value: $value, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                    Text(currency).foregroundStyle(.secondary)
                }
                HStack {
                    Text("Weight each")
                    Spacer()
                    TextField("0", value: $weightKg, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                    Text("kg").foregroundStyle(.secondary)
                }
                TextField("Country of origin, for example Japan", text: $origin)
                    .textInputAutocapitalization(.words)
            } header: {
                Text("For insurance and customs")
            } footer: {
                Text("Country of origin is where it was made, usually printed on the label.")
            }

            Section("Notes") {
                TextField("Notes", text: $notes, axis: .vertical)
            }

            if item != nil {
                Section {
                    Button("Delete item", role: .destructive) { confirmingDelete = true }
                }
            }
        }
        .navigationTitle(item == nil ? "New item" : "Edit item")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if item == nil {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .disabled(!canSave)
            }
        }
        .confirmationDialog("Delete this item?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let item { context.delete(item) }
                dismiss()
            }
        }
        .fullScreenCover(isPresented: $showingCamera) {
            CameraPicker { image in photo = image.jpegForStorage() }
                .ignoresSafeArea()
        }
        .onChange(of: pickerItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    photo = image.jpegForStorage()
                }
                pickerItem = nil
            }
        }
        .onAppear(perform: load)
    }

    private var photoSection: some View {
        Section {
            if let photo, let image = UIImage(data: photo) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: 220)
            }
            HStack(spacing: 20) {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button { showingCamera = true } label: {
                        Label("Take photo", systemImage: "camera")
                    }
                    .buttonStyle(.borderless)
                }
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Label("Choose photo", systemImage: "photo")
                }
                .buttonStyle(.borderless)
                if photo != nil {
                    Spacer()
                    Button(role: .destructive) { photo = nil } label: {
                        Label("Remove", systemImage: "trash")
                    }
                    .buttonStyle(.borderless)
                }
            }
        } footer: {
            Text("A clear photo of the serial plate helps with insurance claims and customs.")
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        guard let item else { return }
        name = item.name
        category = item.category
        serial = item.serial
        quantity = max(1, item.quantity)
        value = item.value
        weightKg = item.weightKg
        origin = item.origin
        notes = item.notes
        photo = item.photo
    }

    private func save() {
        let target: GearItem
        if let item {
            target = item
        } else {
            target = GearItem(name: "")
            context.insert(target)
        }
        target.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        target.categoryRaw = category.rawValue
        target.serial = serial.trimmingCharacters(in: .whitespacesAndNewlines)
        target.quantity = max(1, quantity)
        target.value = value
        target.weightKg = weightKg
        target.origin = origin.trimmingCharacters(in: .whitespacesAndNewlines)
        target.notes = notes
        target.photo = photo
        dismiss()
    }
}

extension UIImage {
    /// Shrinks big camera photos so the database stays small.
    func jpegForStorage(maxSide: CGFloat = 1600) -> Data? {
        let longest = max(size.width, size.height)
        let scale = longest > maxSide ? maxSide / longest : 1
        let newSize = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: newSize, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
        return resized.jpegData(compressionQuality: 0.8)
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    var onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onImage(image)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
