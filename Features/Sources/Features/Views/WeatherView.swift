import SwiftUI
import CoreLocation

public struct WeatherView: View {
    @StateObject private var viewModel = WeatherViewModel()
    @State private var searchText = ""
    @State private var isSearching = false
    
    public init() {}
    
    public var body: some View {
        ZStack {
            backgroundGradient
            
            ScrollView {
                VStack(spacing: 20) {
                    searchBar
                    
                    if viewModel.isLoading {
                        ProgressView("Loading weather...")
                            .padding(.top, 100)
                    } else if let weather = viewModel.weatherResponse {
                        locationHeader(weather.location)
                        currentWeatherCard(weather.current)
                        hourlyForecastSection(weather.hourly)
                        dailyForecastSection(weather.daily)
                        weatherDetailsGrid(weather.current)
                    } else if let error = viewModel.errorMessage {
                        errorView(error)
                    } else {
                        emptyStateView
                    }
                }
                .padding()
            }
            .refreshable {
                await viewModel.refreshWeather()
            }
        }
        .task {
            await viewModel.loadWeather()
        }
    }
    
    private var backgroundGradient: some View {
        LinearGradient(
            gradient: Gradient(colors: gradientColors),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
    
    private var gradientColors: [Color] {
        if let condition = viewModel.weatherResponse?.current.condition {
            switch condition {
            case .clear:
                return [Color(hex: "4FC3F7"), Color(hex: "29B6F6")]
            case .clouds:
                return [Color(hex: "90A4AE"), Color(hex: "607D8B")]
            case .rain, .drizzle:
                return [Color(hex: "5C6BC0"), Color(hex: "3F51B5")]
            case .thunderstorm:
                return [Color(hex: "424242"), Color(hex: "212121")]
            case .snow:
                return [Color(hex: "E1F5FE"), Color(hex: "B3E5FC")]
            default:
                return [Color(hex: "64B5F6"), Color(hex: "42A5F5")]
            }
        }
        return [Color(hex: "64B5F6"), Color(hex: "42A5F5")]
    }
    
    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.white.opacity(0.7))
            
            TextField("Search city...", text: $searchText)
                .foregroundColor(.white)
                .onSubmit {
                    Task {
                        await viewModel.searchCity(searchText)
                    }
                }
            
            if !searchText.isEmpty {
                Button(action: {
                    searchText = ""
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.white.opacity(0.7))
                }
            }
        }
        .padding()
        .background(.white.opacity(0.2))
        .cornerRadius(15)
    }
    
    private func locationHeader(_ location: Location) -> some View {
        VStack(spacing: 4) {
            Text(location.name)
                .font(.largeTitle)
                .fontWeight(.semibold)
                .foregroundColor(.white)
            
            if let country = location.country {
                Text(country)
                    .font(.title3)
                    .foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(.top, 10)
    }
    
    private func currentWeatherCard(_ weather: Weather) -> some View {
        VStack(spacing: 16) {
            Image(systemName: weather.condition.systemImageName)
                .font(.system(size: 80))
                .foregroundColor(.white)
                .symbolEffect(.pulse)
            
            Text("\(Int(weather.temperature))°")
                .font(.system(size: 72, weight: .thin))
                .foregroundColor(.white)
            
            Text(weather.description.capitalized)
                .font(.title2)
                .foregroundColor(.white.opacity(0.9))
            
            HStack(spacing: 20) {
                Label("\(Int(weather.tempMax))°", systemImage: "arrow.up")
                Label("\(Int(weather.tempMin))°", systemImage: "arrow.down")
            }
            .font(.title3)
            .foregroundColor(.white.opacity(0.8))
        }
        .padding(.vertical, 30)
    }
    
    private func hourlyForecastSection(_ forecasts: [Forecast]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Hourly Forecast")
                .font(.headline)
                .foregroundColor(.white)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(forecasts, id: \.date) { forecast in
                        hourlyForecastCard(forecast)
                    }
                }
            }
        }
    }
    
    private func hourlyForecastCard(_ forecast: Forecast) -> some View {
        VStack(spacing: 8) {
            Text(hourFormatter.string(from: forecast.date))
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
            
            Image(systemName: forecast.weather.condition.systemImageName)
                .font(.title2)
                .foregroundColor(.white)
            
            Text("\(Int(forecast.weather.temperature))°")
                .font(.body)
                .fontWeight(.medium)
                .foregroundColor(.white)
            
            if let pop = forecast.pop, pop > 0 {
                Text("\(Int(pop * 100))%")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.6))
            }
        }
        .frame(width: 60)
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .background(.white.opacity(0.15))
        .cornerRadius(12)
    }
    
    private func dailyForecastSection(_ forecasts: [Forecast]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("5-Day Forecast")
                .font(.headline)
                .foregroundColor(.white)
            
            VStack(spacing: 8) {
                ForEach(forecasts, id: \.date) { forecast in
                    dailyForecastRow(forecast)
                }
            }
            .padding()
            .background(.white.opacity(0.15))
            .cornerRadius(15)
        }
    }
    
    private func dailyForecastRow(_ forecast: Forecast) -> some View {
        HStack {
            Text(dayFormatter.string(from: forecast.date))
                .font(.body)
                .foregroundColor(.white)
                .frame(minWidth: 80, alignment: .leading)
            
            Image(systemName: forecast.weather.condition.systemImageName)
                .font(.title3)
                .foregroundColor(.white)
            
            Spacer()
            
            if let pop = forecast.pop, pop > 0 {
                HStack(spacing: 2) {
                    Image(systemName: "drop.fill")
                        .font(.caption)
                    Text("\(Int(pop * 100))%")
                        .font(.caption)
                }
                .foregroundColor(.white.opacity(0.6))
            }
            
            HStack(spacing: 8) {
                Text("\(Int(forecast.weather.tempMax))°")
                    .foregroundColor(.white)
                Text("\(Int(forecast.weather.tempMin))°")
                    .foregroundColor(.white.opacity(0.6))
            }
            .font(.body)
        }
        .padding(.vertical, 4)
    }
    
    private func weatherDetailsGrid(_ weather: Weather) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Details")
                .font(.headline)
                .foregroundColor(.white)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                detailCard(title: "Feels Like", value: "\(Int(weather.feelsLike))°", icon: "thermometer")
                detailCard(title: "Humidity", value: "\(weather.humidity)%", icon: "humidity.fill")
                detailCard(title: "Wind", value: "\(Int(weather.windSpeed)) m/s", icon: "wind")
                detailCard(title: "Pressure", value: "\(weather.pressure) hPa", icon: "gauge")
                detailCard(title: "Visibility", value: "\((weather.visibility ?? 0) / 1000) km", icon: "eye.fill")
                detailCard(title: "Clouds", value: "\(weather.clouds)%", icon: "cloud.fill")
            }
        }
    }
    
    private func detailCard(title: String, value: String, icon: String) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.white.opacity(0.8))
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
                Text(value)
                    .font(.body)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
            }
            
            Spacer()
        }
        .padding()
        .background(.white.opacity(0.15))
        .cornerRadius(12)
    }
    
    private func errorView(_ message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.largeTitle)
                .foregroundColor(.white)
            
            Text("Error")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.white)
            
            Text(message)
                .font(.body)
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
            
            Button(action: {
                Task {
                    await viewModel.loadWeather()
                }
            }) {
                Text("Retry")
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(.white.opacity(0.2))
                    .cornerRadius(10)
            }
        }
        .padding(.top, 100)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "cloud.sun.fill")
                .font(.system(size: 60))
                .foregroundColor(.white)
            
            Text("Weather Now")
                .font(.largeTitle)
                .fontWeight(.semibold)
                .foregroundColor(.white)
            
            Text("Search for a city or allow location access to see weather")
                .font(.body)
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
        }
        .padding(.top, 100)
    }
    
    private var hourFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }
    
    private var dayFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return formatter
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}