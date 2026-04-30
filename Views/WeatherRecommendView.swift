import SwiftUI
import SwiftData

struct WeatherRecommendView: View {
    @Environment(\.modelContext) private var context
    @Query private var allClothing: [Clothing]
    @Query private var allOutfits: [Outfit]

    @StateObject private var weather = WeatherService()
    @State private var manualTemp: Double = 20
    @State private var useManual: Bool = false

    /// 当前用于推荐的温度（来自天气服务或手动输入）
    private var currentTemp: Double? {
        if useManual { return manualTemp }
        return weather.snapshot?.temperature
    }

    private var thicknessSet: Set<Thickness> {
        guard let t = currentTemp else { return [] }
        return WeatherAdvisor.recommendedThickness(forCelsius: t)
    }
    private var seasonSet: Set<Season> {
        guard let t = currentTemp else { return [] }
        return WeatherAdvisor.recommendedSeasons(forCelsius: t)
    }

    private var matchedClothing: [Clothing] {
        guard !thicknessSet.isEmpty else { return [] }
        return allClothing.filter { c in
            let okThickness = thicknessSet.contains(c.thickness)
            let cSeasons = Set(c.seasons)
            let okSeason = !cSeasons.isDisjoint(with: seasonSet)
            return okThickness || okSeason
        }
        .sorted { $0.rating > $1.rating }
    }

    private var matchedOutfits: [Outfit] {
        guard !seasonSet.isEmpty else { return [] }
        return allOutfits.filter { o in
            let oSeasons = Set(o.seasons)
            return !oSeasons.isDisjoint(with: seasonSet) || oSeasons.contains(.allSeason)
        }
        .sorted { $0.rating > $1.rating }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    weatherCard
                    manualCard
                    if currentTemp != nil {
                        recommendOutfits
                        recommendItems
                    }
                }
                .padding()
            }
            .navigationTitle("今日穿搭")
            .onAppear {
                if !useManual && weather.snapshot == nil {
                    weather.requestAndFetch()
                }
            }
            .navigationDestination(for: Outfit.self) { o in
                OutfitDetailView(outfit: o)
            }
            .navigationDestination(for: Clothing.self) { c in
                ClothingDetailView(clothing: c)
            }
        }
    }

    // MARK: - 天气卡
    private var weatherCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("天气").font(.headline)
                Spacer()
                Button {
                    useManual = false
                    weather.requestAndFetch()
                } label: {
                    Label("刷新", systemImage: "arrow.clockwise")
                        .font(.caption)
                }
            }

            if weather.isLoading {
                HStack {
                    ProgressView()
                    Text("获取中...").foregroundStyle(.secondary)
                }
            } else if let snap = weather.snapshot, !useManual {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: snap.symbolName)
                        .font(.system(size: 44))
                        .symbolRenderingMode(.multicolor)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(Int(snap.temperature))°C")
                            .font(.system(size: 36, weight: .bold))
                        Text("体感 \(Int(snap.feelsLike))°C · \(snap.conditionDescription)")
                            .font(.caption).foregroundStyle(.secondary)
                        if !weather.locationName.isEmpty {
                            Text(weather.locationName)
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                }
            } else if let msg = weather.errorMessage, !useManual {
                Text(msg)
                    .font(.footnote)
                    .foregroundStyle(.orange)
            } else if !useManual {
                Text("点击「刷新」获取当前位置天气，或在下方手动输入温度。")
                    .font(.footnote).foregroundStyle(.secondary)
            }

            if let t = currentTemp {
                Text(WeatherAdvisor.summary(forCelsius: t))
                    .font(.subheadline)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.accentColor.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - 手动温度输入
    private var manualCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("手动输入温度", isOn: $useManual)
            if useManual {
                HStack {
                    Text("\(Int(manualTemp))°C")
                        .font(.title2).bold()
                        .frame(width: 70, alignment: .leading)
                    Slider(value: $manualTemp, in: -20...40, step: 1)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - 推荐套装
    private var recommendOutfits: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("推荐搭配 (\(matchedOutfits.count))").font(.headline)
            if matchedOutfits.isEmpty {
                Text("没有合适的现成搭配，去「搭配」标签页创建一个吧。")
                    .font(.footnote).foregroundStyle(.secondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(matchedOutfits.prefix(10)) { o in
                            NavigationLink(value: o) {
                                outfitThumb(o)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func outfitThumb(_ o: Outfit) -> some View {
        VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.tertiarySystemBackground))
                if let img = ImageStore.load(o.coverImageFileName) {
                    Image(uiImage: img).resizable().scaledToFill()
                } else {
                    Image(systemName: "rectangle.stack")
                        .font(.system(size: 30))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 140, height: 140)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            Text(o.displayName).font(.caption).lineLimit(1).frame(width: 140)
        }
    }

    // MARK: - 推荐单品
    private var recommendItems: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("推荐单品 (\(matchedClothing.count))").font(.headline)
                Spacer()
                Text("按厚度 / 季节匹配").font(.caption2).foregroundStyle(.secondary)
            }
            if matchedClothing.isEmpty {
                Text("衣橱里还没有合适这个温度的衣服。")
                    .font(.footnote).foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 10)],
                          spacing: 10) {
                    ForEach(matchedClothing.prefix(20)) { c in
                        NavigationLink(value: c) {
                            ClothingCard(clothing: c)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
