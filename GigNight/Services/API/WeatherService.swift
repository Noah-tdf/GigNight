import Foundation

struct DayForecast: Equatable {
    let high: Double
    let low: Double
    let precipitationChance: Int?
    let code: Int
    let unitSymbol: String

    /// WMO weather codes → SF Symbols.
    var symbol: String {
        switch code {
        case 0: "sun.max.fill"
        case 1, 2: "cloud.sun.fill"
        case 3: "cloud.fill"
        case 45, 48: "cloud.fog.fill"
        case 51...57: "cloud.drizzle.fill"
        case 61...67, 80...82: "cloud.rain.fill"
        case 71...77, 85, 86: "cloud.snow.fill"
        case 95...99: "cloud.bolt.rain.fill"
        default: "cloud.fill"
        }
    }

    var summary: String {
        switch code {
        case 0: "Clear skies"
        case 1, 2: "Partly cloudy"
        case 3: "Overcast"
        case 45, 48: "Foggy"
        case 51...57: "Drizzle"
        case 61...67, 80...82: "Rain"
        case 71...77, 85, 86: "Snow"
        case 95...99: "Thunderstorms"
        default: "Mixed conditions"
        }
    }

    /// A short tip for the night out.
    var advice: String {
        switch code {
        case 71...77, 85, 86: "Dress warm and leave early — roads may be slow."
        case 61...67, 80...82, 95...99: "Bring a rain jacket for the line outside."
        default: high < 3 ? "Cold night — check the coat check." : "Good night to get there early."
        }
    }
}

private struct OpenMeteoResponse: Decodable {
    struct Daily: Decodable {
        let time: [String]
        let weatherCode: [Int?]
        let high: [Double?]
        let low: [Double?]
        let precipitation: [Int?]?

        enum CodingKeys: String, CodingKey {
            case time
            case weatherCode = "weather_code"
            case high = "temperature_2m_max"
            case low = "temperature_2m_min"
            case precipitation = "precipitation_probability_max"
        }
    }
    let daily: Daily
}

/// Open-Meteo forecast API — free, no key. Forecasts reach 16 days ahead.
struct WeatherService {
    static let forecastRange = 0...15

    func forecast(latitude: Double, longitude: Double, on date: Date) async throws -> DayForecast? {
        // Local calendar day (ISO formatting would use UTC and can shift an evening show to the next day).
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        let day = formatter.string(from: date)
        let fahrenheit = Locale.current.measurementSystem == .us

        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "start_date", value: day),
            URLQueryItem(name: "end_date", value: day),
            URLQueryItem(name: "temperature_unit", value: fahrenheit ? "fahrenheit" : "celsius"),
        ]
        guard let url = components.url else { return nil }

        let response: OpenMeteoResponse = try await HTTPClient.shared.get(url)
        let daily = response.daily
        guard let high = daily.high.first ?? nil, let low = daily.low.first ?? nil else { return nil }
        return DayForecast(
            high: high,
            low: low,
            precipitationChance: daily.precipitation?.first ?? nil,
            code: daily.weatherCode.first.flatMap { $0 } ?? 3,
            unitSymbol: fahrenheit ? "°F" : "°C"
        )
    }
}
