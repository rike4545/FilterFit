import Combine
import CoreLocation
import Foundation
import SwiftUI

struct GarageWeatherView: View {
    @StateObject private var viewModel = GarageWeatherViewModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: viewModel.snapshot?.verdict.systemImage ?? "cloud.sun.fill")
                    .font(.dyslexic(.title3).weight(.semibold))
                    .foregroundStyle(viewModel.snapshot?.verdict.color ?? AppColors.teal)
                    .frame(width: 40, height: 40)
                    .background((viewModel.snapshot?.verdict.color ?? AppColors.teal).opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(String.localized("weather.card.title", defaultValue: "Garage Weather"))
                        .font(.dyslexic(.headline))
                        .foregroundStyle(AppColors.textPrimary)

                    Text(viewModel.subtitle)
                        .font(.dyslexic(.subheadline))
                        .foregroundStyle(AppColors.textSecondary)
                }

                Spacer(minLength: 8)
            }

            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppColors.cardSoft)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(AppColors.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .task {
            await viewModel.loadIfPossible()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView(String.localized("weather.loading", defaultValue: "Checking conditions..."))
                .frame(maxWidth: .infinity, alignment: .leading)

        case .needsPermission:
            Button {
                viewModel.requestLocation()
            } label: {
                Label(String.localized("weather.enable_location", defaultValue: "Use My Location"), systemImage: "location.fill")
                    .foregroundStyle(AppColors.foreground(on: AppColors.teal))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.teal)
            .accessibilityHint(String.localized("weather.enable_location.hint", defaultValue: "Allows FilterFit to check local weather for outdoor car work and detailing."))

        case .unavailable:
            Text(String.localized("weather.unavailable", defaultValue: "Weather is unavailable right now."))
                .font(.dyslexic(.footnote))
                .foregroundStyle(AppColors.textSecondary)

        case .loaded(let snapshot):
            VStack(alignment: .leading, spacing: 12) {
                Text(snapshot.verdict.title)
                    .font(.dyslexic(.title3).bold())
                    .foregroundStyle(snapshot.verdict.color)

                Text(snapshot.reason)
                    .font(.dyslexic(.footnote))
                    .foregroundStyle(AppColors.textSecondary)

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        weatherMetric(snapshot.temperatureText, icon: "thermometer.medium")
                        weatherMetric(snapshot.precipitationText, icon: "cloud.rain.fill")
                        weatherMetric(snapshot.windText, icon: "wind")
                    }

                    VStack(spacing: 8) {
                        weatherMetric(snapshot.temperatureText, icon: "thermometer.medium")
                        weatherMetric(snapshot.precipitationText, icon: "cloud.rain.fill")
                        weatherMetric(snapshot.windText, icon: "wind")
                    }
                }

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: snapshot.verdict.suggestionIcon)
                        .font(.dyslexic(.caption).weight(.semibold))
                        .foregroundStyle(snapshot.verdict.color)
                        .accessibilityHidden(true)

                    Text(snapshot.verdict.suggestion)
                        .font(.dyslexic(.caption))
                        .foregroundStyle(AppColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(snapshot.verdict.color.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func weatherMetric(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.dyslexic(.caption).weight(.semibold))
            .foregroundStyle(AppColors.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity)
            .background(AppColors.cardSoft)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

@MainActor
private final class GarageWeatherViewModel: NSObject, ObservableObject, CLLocationManagerDelegate {
    enum State {
        case idle
        case loading
        case needsPermission
        case unavailable
        case loaded(GarageWeatherSnapshot)
    }

    @Published private(set) var state: State = .idle
    @Published private(set) var snapshot: GarageWeatherSnapshot?

    private let locationManager = CLLocationManager()
    private var didRequestWeather = false

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyThreeKilometers
    }

    var subtitle: String {
        switch state {
        case .loaded:
            return String.localized("weather.card.subtitle.loaded", defaultValue: "A quick check before outdoor work or detailing.")
        case .needsPermission:
            return String.localized("weather.card.subtitle.permission", defaultValue: "Use local weather to judge outdoor car work.")
        default:
            return String.localized("weather.card.subtitle.default", defaultValue: "Good day to detail or work outside?")
        }
    }

    func loadIfPossible() async {
        guard !didRequestWeather else { return }

        switch locationManager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            didRequestWeather = true
            state = .loading
            locationManager.requestLocation()
        case .notDetermined:
            state = .needsPermission
        case .denied, .restricted:
            state = .needsPermission
        @unknown default:
            state = .unavailable
        }
    }

    func requestLocation() {
        switch locationManager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            didRequestWeather = true
            state = .loading
            locationManager.requestLocation()
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            state = .needsPermission
        @unknown default:
            state = .unavailable
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            let status = locationManager.authorizationStatus
            guard status == .authorizedAlways || status == .authorizedWhenInUse else {
                if status == .denied || status == .restricted {
                    state = .needsPermission
                }
                return
            }

            didRequestWeather = true
            state = .loading
            locationManager.requestLocation()
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            await fetchWeather(for: location.coordinate)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            state = .unavailable
        }
    }

    private func fetchWeather(for coordinate: CLLocationCoordinate2D) async {
        do {
            let response = try await OpenMeteoClient.fetchWeather(for: coordinate)
            let snapshot = GarageWeatherSnapshot(response: response)
            self.snapshot = snapshot
            state = .loaded(snapshot)
        } catch {
            state = .unavailable
        }
    }
}

private struct GarageWeatherSnapshot: Equatable {
    let verdict: GarageWeatherVerdict
    let reason: String
    let temperatureText: String
    let precipitationText: String
    let windText: String

    init(response: OpenMeteoResponse) {
        let temperature = response.current.temperature
        let precipitation = response.current.precipitation
        let wind = response.current.windSpeed
        let weatherCode = response.current.weatherCode
        let isDay = response.current.isDay == 1

        temperatureText = String(
            format: String.localized("weather.temperature.format", defaultValue: "%.0f°"),
            locale: AppLanguagePreference.currentLocale,
            temperature
        )
        precipitationText = String(
            format: String.localized("weather.precipitation.format", defaultValue: "%.2f in"),
            locale: AppLanguagePreference.currentLocale,
            precipitation
        )
        windText = String(
            format: String.localized("weather.wind.format", defaultValue: "%.0f mph"),
            locale: AppLanguagePreference.currentLocale,
            wind
        )

        verdict = GarageWeatherVerdict.verdict(
            temperature: temperature,
            precipitation: precipitation,
            wind: wind,
            weatherCode: weatherCode,
            isDay: isDay
        )
        reason = verdict.reason(
            temperature: temperature,
            precipitation: precipitation,
            wind: wind,
            weatherCode: weatherCode,
            isDay: isDay
        )
    }
}

private enum GarageWeatherVerdict: Equatable {
    case great
    case okay
    case wait

    var title: String {
        switch self {
        case .great: return String.localized("weather.verdict.great", defaultValue: "Great day to work")
        case .okay: return String.localized("weather.verdict.okay", defaultValue: "Okay with caution")
        case .wait: return String.localized("weather.verdict.wait", defaultValue: "Maybe wait")
        }
    }

    var systemImage: String {
        switch self {
        case .great: return "sun.max.fill"
        case .okay: return "cloud.sun.fill"
        case .wait: return "cloud.rain.fill"
        }
    }

    var color: Color {
        switch self {
        case .great: return AppColors.successGreen
        case .okay: return AppColors.amber
        case .wait: return AppColors.warningOrange
        }
    }

    /// A concrete next step tailored to the conditions: encourage outdoor
    /// service when it's nice out, steer toward indoor tasks when it isn't.
    var suggestion: String {
        switch self {
        case .great:
            return String.localized("weather.suggestion.great", defaultValue: "Good window to knock out an oil change or filter swap.")
        case .okay:
            return String.localized("weather.suggestion.okay", defaultValue: "Fine for a quick job — save wax and open panels for a calmer day.")
        case .wait:
            return String.localized("weather.suggestion.wait", defaultValue: "Better for indoor tasks: order filters, log service, or plan your next change.")
        }
    }

    var suggestionIcon: String {
        switch self {
        case .great: return "checkmark.circle.fill"
        case .okay: return "hand.raised.fill"
        case .wait: return "house.fill"
        }
    }

    static func verdict(
        temperature: Double,
        precipitation: Double,
        wind: Double,
        weatherCode: Int,
        isDay: Bool
    ) -> GarageWeatherVerdict {
        if !isDay || weatherCode >= 51 || precipitation >= 0.02 || wind >= 22 || temperature < 40 || temperature > 92 {
            return .wait
        }

        if precipitation > 0 || wind >= 14 || temperature < 52 || temperature > 86 {
            return .okay
        }

        return .great
    }

    func reason(temperature: Double, precipitation: Double, wind: Double, weatherCode: Int, isDay: Bool) -> String {
        if !isDay {
            return String.localized("weather.reason.dark", defaultValue: "Daylight is limited, so save detailing and outside work for tomorrow.")
        }
        if weatherCode >= 51 || precipitation >= 0.02 {
            return String.localized("weather.reason.rain", defaultValue: "Wet weather is poor for detailing and can make driveway work slippery.")
        }
        if wind >= 22 {
            return String.localized("weather.reason.wind", defaultValue: "Wind is high enough to blow dust onto paint, glass, and open parts.")
        }
        if temperature < 40 {
            return String.localized("weather.reason.cold", defaultValue: "It is cold enough that detailing products, plastic clips, and hands may not cooperate.")
        }
        if temperature > 92 {
            return String.localized("weather.reason.hot", defaultValue: "Heat and sun can flash-dry detailing products and make outdoor work rough.")
        }
        if self == .okay {
            return String.localized("weather.reason.okay", defaultValue: "Workable for a short outside job; be cautious with washing, wax, and open panels.")
        }

        return String.localized("weather.reason.great", defaultValue: "Dry, mild conditions make this a good window for detailing or driveway work.")
    }
}

private enum OpenMeteoClient {
    static func fetchWeather(for coordinate: CLLocationCoordinate2D) async throws -> OpenMeteoResponse {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(coordinate.latitude)),
            URLQueryItem(name: "longitude", value: String(coordinate.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,precipitation,wind_speed_10m,weather_code,is_day"),
            URLQueryItem(name: "temperature_unit", value: "fahrenheit"),
            URLQueryItem(name: "wind_speed_unit", value: "mph"),
            URLQueryItem(name: "precipitation_unit", value: "inch"),
            URLQueryItem(name: "timezone", value: "auto")
        ]

        let (data, response) = try await URLSession.shared.data(from: components.url!)
        guard let httpResponse = response as? HTTPURLResponse, 200..<300 ~= httpResponse.statusCode else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
    }
}

private struct OpenMeteoResponse: Decodable {
    let current: Current

    struct Current: Decodable {
        let temperature: Double
        let precipitation: Double
        let windSpeed: Double
        let weatherCode: Int
        let isDay: Int

        enum CodingKeys: String, CodingKey {
            case temperature = "temperature_2m"
            case precipitation
            case windSpeed = "wind_speed_10m"
            case weatherCode = "weather_code"
            case isDay = "is_day"
        }
    }
}

#Preview {
    GarageWeatherView()
}
