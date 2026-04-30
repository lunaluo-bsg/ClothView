import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            ClothingListView()
                .tabItem {
                    Label("衣橱", systemImage: "tshirt")
                }

            OutfitListView()
                .tabItem {
                    Label("搭配", systemImage: "rectangle.stack")
                }

            WeatherRecommendView()
                .tabItem {
                    Label("今日穿搭", systemImage: "cloud.sun")
                }
        }
    }
}

#Preview {
    RootTabView()
        .modelContainer(for: [Clothing.self, Outfit.self], inMemory: true)
}
