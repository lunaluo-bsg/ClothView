import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        ClothingListView()
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Clothing.self, inMemory: true)
}
