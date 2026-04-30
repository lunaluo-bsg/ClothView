# ClothView · 我的衣橱 (iOS)

一个用 **SwiftUI + SwiftData** 写的衣橱管理 app，专门解决「年年买衣服，但忘了自己有什么」的烦恼。

## 功能

- 👗 **衣物管理 (CRUD)**：照片、类型、品牌、型号、季节(可多选)、厚度、颜色、喜欢程度、购买年份、价格、币种、备注
- 🧩 **互相搭配关系**：A 搭 B，B 这边自动看到 A
- 📚 **整套搭配 (Outfit)**：把多件单品组合成一套，记录场合、季节、上次穿着日期
- 🌤️ **今日穿搭推荐**：基于位置的 WeatherKit 实时温度（或手动输入），按厚度 + 季节自动从衣橱里匹配单品和现成搭配
- ☁️ **iCloud 同步**：通过 SwiftData + CloudKit 在多设备间自动同步（照片本地保存，仅元数据同步）
- 🔍 搜索 + 类型/季节/场合筛选

## 项目结构

```
ClothView/
├── ClothViewApp.swift             # @main + ModelContainer (CloudKit)
├── Models/
│   ├── Clothing.swift             # 单品模型
│   └── Outfit.swift               # 整套搭配模型
├── Utilities/
│   ├── ImageStore.swift           # 图片读写 + Color↔Hex
│   └── WeatherService.swift       # WeatherKit + 温度推荐规则
└── Views/
    ├── RootTabView.swift          # 三个 Tab
    ├── ContentView.swift
    ├── ClothingListView.swift     # 衣橱网格 + 搜索 + 筛选
    ├── ClothingFormView.swift     # 衣物新增/编辑 (PhotosPicker)
    ├── ClothingDetailView.swift   # 详情 + 搭配关系管理
    ├── OutfitListView.swift       # 搭配列表
    ├── OutfitFormView.swift       # 搭配新增/编辑 + 单品多选
    ├── OutfitDetailView.swift     # 搭配详情 + "今天穿了"
    └── WeatherRecommendView.swift # 今日穿搭推荐
```

## 在 Xcode 中接入

1. 打开 **Xcode 15+**（需要 iOS 17 SDK）。
2. `File → New → Project…` → **iOS → App**：
   - Product Name: `ClothView`
   - Interface: **SwiftUI**, Language: **Swift**, Storage: **None**
3. **删除模板生成的 `ContentView.swift` 和 `ClothViewApp.swift`**。
4. 把仓库 `ClothView/` 下的所有文件夹（`Models/`, `Utilities/`, `Views/`）和根目录的两个 .swift 文件拖入工程，勾选 *Copy items if needed* + *Create groups*。
5. **Target → Info** 中加入权限说明：
   - `Privacy - Photo Library Usage Description` → "用于选择衣服照片"
   - `Privacy - Location When In Use Usage Description` → "用于获取当前位置天气以推荐穿搭"
6. 选 iOS 17+ 模拟器或真机 → ⌘R。

### ☁️ 启用 iCloud 同步（可选但推荐）

1. **Target → Signing & Capabilities → + Capability**：
   - 添加 **iCloud**，勾选 **CloudKit**，点 **+** 创建 Container（建议 `iCloud.com.<yourname>.ClothView`）
   - 添加 **Background Modes** → 勾选 **Remote notifications**
   - 添加 **Push Notifications**
2. 用同一 Apple ID 登录两台设备即可自动同步。
3. 照片保存在 App 沙盒，**不会**通过 CloudKit 同步；只有 SwiftData 中的元数据会同步。如果需要图片云同步，可以把 `Clothing.imageFileName` 改成 `@Attribute(.externalStorage) var imageData: Data?`。

> 没启用 CloudKit 也能跑 —— `ClothViewApp.swift` 在 CloudKit 初始化失败时会自动降级为本地存储。

### 🌤️ 启用 WeatherKit（可选）

1. **Target → Signing & Capabilities → + Capability → WeatherKit**（需付费 Apple Developer 账号）。
2. 在 Apple Developer 后台 Identifiers 里给 App ID 勾选 WeatherKit Capability。
3. 重新构建即可。`WeatherService.swift` 已用 `#if canImport(WeatherKit)` 保护，未启用时会提示手动输入温度。

> 没有付费账号也能用 —— 天气页有滑块手动输入温度，推荐逻辑完全一样。

## 推荐逻辑速查

| 温度 (℃) | 推荐厚度 | 推荐季节 |
| --- | --- | --- |
| < 0 | 加厚 / 厚 | 冬 |
| 0–10 | 厚 / 中等 | 秋 / 冬 |
| 10–18 | 中等 / 薄 | 春 / 秋 |
| 18–25 | 薄 / 超薄 | 春 / 夏 |
| ≥ 25 | 超薄 / 薄 | 夏 |

衣橱中只要厚度或季节命中任意一档，就会进入「推荐单品」列表，并按 ❤️ 喜欢程度排序。规则在 [ClothView/Utilities/WeatherService.swift](ClothView/Utilities/WeatherService.swift)。

## 数据存储

- 结构化数据：SwiftData (SQLite + CloudKit Mirror)
- 照片：App 沙盒 `Documents/photos/<uuid>.jpg`

—— Have fun 👗
