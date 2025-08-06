import Foundation
import CoreLocation

public enum WeatherError: Error {
    case invalidURL
    case noData
    case decodingError
    case networkError(String)
    case apiKeyMissing
}

public protocol WeatherServiceProtocol: Sendable {
    func fetchWeather(for location: CLLocationCoordinate2D) async throws -> WeatherResponse
    func fetchWeather(for city: String) async throws -> WeatherResponse
}

public final class WeatherService: WeatherServiceProtocol, @unchecked Sendable {
    private let apiKey = "YOUR_API_KEY_HERE"
    private let baseURL = "https://api.openweathermap.org/data/2.5"
    private let session: URLSession
    
    public init(session: URLSession = .shared) {
        self.session = session
    }
    
    public func fetchWeather(for location: CLLocationCoordinate2D) async throws -> WeatherResponse {
        let currentWeather = try await fetchCurrentWeather(lat: location.latitude, lon: location.longitude)
        let forecast = try await fetchForecast(lat: location.latitude, lon: location.longitude)
        
        return WeatherResponse(
            location: Location(
                name: currentWeather.name,
                lat: location.latitude,
                lon: location.longitude,
                country: currentWeather.sys.country
            ),
            current: mapToWeather(from: currentWeather),
            hourly: mapToHourlyForecast(from: forecast),
            daily: mapToDailyForecast(from: forecast)
        )
    }
    
    public func fetchWeather(for city: String) async throws -> WeatherResponse {
        let location = try await geocodeCity(city)
        return try await fetchWeather(for: CLLocationCoordinate2D(latitude: location.lat, longitude: location.lon))
    }
    
    private func fetchCurrentWeather(lat: Double, lon: Double) async throws -> OpenWeatherCurrentResponse {
        guard !apiKey.isEmpty && apiKey != "YOUR_API_KEY_HERE" else {
            throw WeatherError.apiKeyMissing
        }
        
        let urlString = "\(baseURL)/weather?lat=\(lat)&lon=\(lon)&appid=\(apiKey)&units=metric"
        guard let url = URL(string: urlString) else {
            throw WeatherError.invalidURL
        }
        
        do {
            let (data, _) = try await session.data(from: url)
            let response = try JSONDecoder().decode(OpenWeatherCurrentResponse.self, from: data)
            return response
        } catch {
            throw WeatherError.networkError(error.localizedDescription)
        }
    }
    
    private func fetchForecast(lat: Double, lon: Double) async throws -> OpenWeatherForecastResponse {
        guard !apiKey.isEmpty && apiKey != "YOUR_API_KEY_HERE" else {
            throw WeatherError.apiKeyMissing
        }
        
        let urlString = "\(baseURL)/forecast?lat=\(lat)&lon=\(lon)&appid=\(apiKey)&units=metric"
        guard let url = URL(string: urlString) else {
            throw WeatherError.invalidURL
        }
        
        do {
            let (data, _) = try await session.data(from: url)
            let response = try JSONDecoder().decode(OpenWeatherForecastResponse.self, from: data)
            return response
        } catch {
            throw WeatherError.networkError(error.localizedDescription)
        }
    }
    
    private func geocodeCity(_ city: String) async throws -> (lat: Double, lon: Double) {
        guard !apiKey.isEmpty && apiKey != "YOUR_API_KEY_HERE" else {
            throw WeatherError.apiKeyMissing
        }
        
        let urlString = "https://api.openweathermap.org/geo/1.0/direct?q=\(city)&limit=1&appid=\(apiKey)"
        guard let url = URL(string: urlString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "") else {
            throw WeatherError.invalidURL
        }
        
        do {
            let (data, _) = try await session.data(from: url)
            let locations = try JSONDecoder().decode([GeocodingResponse].self, from: data)
            guard let first = locations.first else {
                throw WeatherError.noData
            }
            return (lat: first.lat, lon: first.lon)
        } catch {
            throw WeatherError.networkError(error.localizedDescription)
        }
    }
    
    private func mapToWeather(from response: OpenWeatherCurrentResponse) -> Weather {
        return Weather(
            temperature: response.main.temp,
            feelsLike: response.main.feels_like,
            tempMin: response.main.temp_min,
            tempMax: response.main.temp_max,
            pressure: response.main.pressure,
            humidity: response.main.humidity,
            visibility: response.visibility,
            windSpeed: response.wind.speed,
            windDeg: response.wind.deg,
            clouds: response.clouds.all,
            description: response.weather.first?.description ?? "",
            icon: response.weather.first?.icon ?? "",
            condition: mapCondition(from: response.weather.first?.main ?? "")
        )
    }
    
    private func mapToHourlyForecast(from response: OpenWeatherForecastResponse) -> [Forecast] {
        return Array(response.list.prefix(8)).map { item in
            Forecast(
                date: Date(timeIntervalSince1970: TimeInterval(item.dt)),
                weather: Weather(
                    temperature: item.main.temp,
                    feelsLike: item.main.feels_like,
                    tempMin: item.main.temp_min,
                    tempMax: item.main.temp_max,
                    pressure: item.main.pressure,
                    humidity: item.main.humidity,
                    visibility: item.visibility,
                    windSpeed: item.wind.speed,
                    windDeg: item.wind.deg,
                    clouds: item.clouds.all,
                    description: item.weather.first?.description ?? "",
                    icon: item.weather.first?.icon ?? "",
                    condition: mapCondition(from: item.weather.first?.main ?? "")
                ),
                pop: item.pop
            )
        }
    }
    
    private func mapToDailyForecast(from response: OpenWeatherForecastResponse) -> [Forecast] {
        var dailyForecasts: [Forecast] = []
        var processedDays: Set<String> = []
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        
        for item in response.list {
            let date = Date(timeIntervalSince1970: TimeInterval(item.dt))
            let dayString = formatter.string(from: date)
            
            if !processedDays.contains(dayString) && date.timeIntervalSince(Date()) > 0 {
                processedDays.insert(dayString)
                dailyForecasts.append(
                    Forecast(
                        date: date,
                        weather: Weather(
                            temperature: item.main.temp,
                            feelsLike: item.main.feels_like,
                            tempMin: item.main.temp_min,
                            tempMax: item.main.temp_max,
                            pressure: item.main.pressure,
                            humidity: item.main.humidity,
                            visibility: item.visibility,
                            windSpeed: item.wind.speed,
                            windDeg: item.wind.deg,
                            clouds: item.clouds.all,
                            description: item.weather.first?.description ?? "",
                            icon: item.weather.first?.icon ?? "",
                            condition: mapCondition(from: item.weather.first?.main ?? "")
                        ),
                        pop: item.pop
                    )
                )
                
                if dailyForecasts.count >= 5 {
                    break
                }
            }
        }
        
        return dailyForecasts
    }
    
    private func mapCondition(from string: String) -> WeatherCondition {
        switch string {
        case "Clear":
            return .clear
        case "Clouds":
            return .clouds
        case "Rain":
            return .rain
        case "Drizzle":
            return .drizzle
        case "Thunderstorm":
            return .thunderstorm
        case "Snow":
            return .snow
        case "Mist":
            return .mist
        case "Smoke":
            return .smoke
        case "Haze":
            return .haze
        case "Dust":
            return .dust
        case "Fog":
            return .fog
        case "Sand":
            return .sand
        case "Ash":
            return .ash
        case "Squall":
            return .squall
        case "Tornado":
            return .tornado
        default:
            return .clear
        }
    }
}

private struct OpenWeatherCurrentResponse: Codable {
    let coord: Coord
    let weather: [WeatherItem]
    let main: Main
    let visibility: Int?
    let wind: Wind
    let clouds: Clouds
    let dt: Int
    let sys: Sys
    let timezone: Int
    let id: Int
    let name: String
    let cod: Int
}

private struct OpenWeatherForecastResponse: Codable {
    let cod: String
    let message: Int
    let cnt: Int
    let list: [ForecastItem]
    let city: City
}

private struct ForecastItem: Codable {
    let dt: Int
    let main: Main
    let weather: [WeatherItem]
    let clouds: Clouds
    let wind: Wind
    let visibility: Int?
    let pop: Double?
    let sys: ForecastSys
    let dt_txt: String
}

private struct Coord: Codable {
    let lon: Double
    let lat: Double
}

private struct WeatherItem: Codable {
    let id: Int
    let main: String
    let description: String
    let icon: String
}

private struct Main: Codable {
    let temp: Double
    let feels_like: Double
    let temp_min: Double
    let temp_max: Double
    let pressure: Int
    let humidity: Int
    let sea_level: Int?
    let grnd_level: Int?
}

private struct Wind: Codable {
    let speed: Double
    let deg: Int
    let gust: Double?
}

private struct Clouds: Codable {
    let all: Int
}

private struct Sys: Codable {
    let type: Int?
    let id: Int?
    let country: String?
    let sunrise: Int
    let sunset: Int
}

private struct ForecastSys: Codable {
    let pod: String
}

private struct City: Codable {
    let id: Int
    let name: String
    let coord: Coord
    let country: String
    let population: Int?
    let timezone: Int
    let sunrise: Int
    let sunset: Int
}

private struct GeocodingResponse: Codable {
    let name: String
    let lat: Double
    let lon: Double
    let country: String?
    let state: String?
}