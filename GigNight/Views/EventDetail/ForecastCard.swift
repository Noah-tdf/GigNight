import SwiftUI

/// Show-day weather from Open-Meteo.
struct ForecastCard: View {
    let forecast: DayForecast
    let date: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel("Show-day forecast")
            HStack(spacing: 16) {
                Image(systemName: forecast.symbol)
                    .symbolRenderingMode(.multicolor)
                    .font(.system(size: 34))
                    .frame(width: 52)

                VStack(alignment: .leading, spacing: 3) {
                    Text(forecast.summary)
                        .font(.poster(24))
                        .foregroundStyle(Theme.text)
                    Text(forecast.advice)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textSecondary)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(Int(forecast.high.rounded()))\(forecast.unitSymbol)")
                        .font(.poster(28))
                        .foregroundStyle(Theme.text)
                    Text("Low \(Int(forecast.low.rounded()))°")
                        .font(.mono(11, weight: .semibold))
                        .foregroundStyle(Theme.textTertiary)
                    if let rain = forecast.precipitationChance {
                        Label("\(rain)%", systemImage: "drop.fill")
                            .font(.mono(11, weight: .semibold))
                            .foregroundStyle(Theme.sky)
                    }
                }
            }
            .cardStyle()
        }
    }
}
