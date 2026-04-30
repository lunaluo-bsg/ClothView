import SwiftUI
import SwiftData

@main
struct ClothViewApp: App {

    /// 同时支持 iCloud 同步与本地降级。
    /// 要让 CloudKit 同步真正生效，需要在 Xcode 的 Target → Signing & Capabilities 中：
    ///   1) 添加 "iCloud" capability，勾选 CloudKit
    ///   2) 添加 "Background Modes" → "Remote notifications"
    ///   3) 创建 / 选中一个 CloudKit Container（如 iCloud.com.yourname.ClothView）
    /// 之后保留下面 cloudKitDatabase: .automatic，SwiftData 会自动同步。
    let container: ModelContainer = {
        let schema = Schema([Clothing.self, Outfit.self])
        do {
            let cloudConfig = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .automatic
            )
            return try ModelContainer(for: schema, configurations: cloudConfig)
        } catch {
            print("[ClothView] CloudKit 初始化失败，降级为本地: \(error)")
            let localConfig = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .none
            )
            // swiftlint:disable:next force_try
            return try! ModelContainer(for: schema, configurations: localConfig)
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootTabView()
        }
        .modelContainer(container)
    }
}
