import Foundation
import CoreLocation

#if canImport(WeatherKit)
import WeatherKit
#endif

/// 简化的天气信息
struct WeatherSnapshot {
    let temperature: Double          // 摄氏度
    let feelsLike: Double
    let conditionDescription: String // "Sunny" / "Rainy" 等
    let symbolName: String           // SF Symbols 名
    let isRainy: Bool
    let isSnowy: Bool
}

/// 把温度映射成推荐的厚度/季节，统一规则。
enum WeatherAdvisor {

    /// 根据温度返回推荐的厚度集合（多个挡）
    static func recommendedThickness(forCelsius t: Double) -> Set<Thickness> {
        switch t {
        case ..<0:    return [.ultraThick, .thick]
        case 0..<10:  return [.thick, .medium]
        case 10..<18: return [.medium, .thin]
        case 18..<25: return [.thin, .ultraThin]
        default:      return [.ultraThin, .thin]
        }
    }

    /// 根据温度返回最贴合的季节
    static func recommendedSeasons(forCelsius t: Double) -> Set<Season> {
        switch t {
        case ..<5:    return [.winter, .allSeason]
        case 5..<15:  return [.autumn, .winter, .allSeason]
        case 15..<22: return [.spring, .autumn, .allSeason]
        case 22..<28: return [.spring, .summer, .allSeason]
        default:      return [.summer, .allSeason]
        }
    }

    /// 一句温度建议
    static func summary(forCelsius t: Double) -> String {
        switch t {
        case ..<0:    return "极冷，建议羽绒/加厚外套 + 围巾。"
        case 0..<10:  return "偏冷，厚外套 + 内搭毛衣。"
        case 10..<18: return "凉爽，风衣/夹克 + 长袖。"
        case 18..<25: return "舒适，长袖或薄外套即可。"
        case 25..<30: return "偏热，短袖/连衣裙最佳。"
        default:      return "炎热，建议透气短袖/裙子。"
        }
    }
}

// MARK: - WeatherKit 拉取（需要 Apple 付费账号 + 在 Capabilities 中启用 WeatherKit）
@MainActor
final class WeatherService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var snapshot: WeatherSnapshot?
    @Published var locationName: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let locationManager = CLLocationManager()

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func requestAndFetch() {
        errorMessage = nil
        isLoading = true
        let status = locationManager.authorizationStatus
        switch status {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            errorMessage = "已拒绝定位权限，请到设置里开启，或使用下方手动输入温度。"
            isLoading = false
        default:
            locationManager.requestLocation()
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            let status = manager.authorizationStatus
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                manager.requestLocation()
            } else if status == .denied || status == .restricted {
                self.errorMessage = "已拒绝定位权限。"
                self.isLoading = false
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.errorMessage = "定位失败：\(error.localizedDescription)"
            self.isLoading = false
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager,
                                     didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        Task { @MainActor in
            await self.fetchWeather(at: loc)
            await self.reverseGeocode(loc)
        }
    }

    private func reverseGeocode(_ loc: CLLocation) async {
        let geo = CLGeocoder()
        if let placemark = try? await geo.reverseGeocodeLocation(loc).first {
            self.locationName = [placemark.locality,
                                 placemark.administrativeArea]
                .compactMap { $0 }.joined(separator: ", ")
        }
    }

    private func fetchWeather(at loc: CLLocation) async {
        #if canImport(WeatherKit)
        do {
            let weather = try await WeatherService.weatherKitInstance.weather(for: loc)
            let cur = weather.currentWeather
            self.snapshot = WeatherSnapshot(
                temperature: cur.temperature.converted(to: .celsius).value,
                feelsLike: cur.apparentTemperature.converted(to: .celsius).value,
                conditionDescription: cur.condition.description,
                symbolName: cur.symbolName,
                isRainy: cur.condition == .rain || cur.condition == .heavyRain || cur.condition == .drizzle,
                isSnowy: cur.condition == .snow || cur.condition == .heavySnow
            )
            self.errorMessage = nil
        } catch {
            self.errorMessage = "WeatherKit 获取失败：\(error.localizedDescription)。可在下方手动输入温度。"
        }
        #else
        self.errorMessage = "当前编译环境未包含 WeatherKit，请手动输入温度。"
        #endif
        self.isLoading = false
    }

    #if canImport(WeatherKit)
    private static let weatherKitInstance = WeatherKit.WeatherService.shared
    #endif
}
