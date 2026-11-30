import SwiftUI
import SwiftData

@main
struct GearCaseApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [GearItem.self, Kit.self])
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            GearListView()
                .tabItem { Label("Gear", systemImage: "camera") }
            KitListView()
                .tabItem { Label("Kits", systemImage: "shippingbox") }
        }
    }
}
