import Foundation

public struct Weather: Codable, Equatable, Sendable {
    public let temperature: Double
    public let feelsLike: Double
    public let tempMin: Double
    public let tempMax: Double
    public let pressure: Int
    public let humidity: Int
    public let visibility: Int?
    public let windSpeed: Double
    public let windDeg: Int
    public let clouds: Int
    public let description: String
    public let icon: String
    public let condition: WeatherCondition
    
    public init(
        temperature: Double,
        feelsLike: Double,
        tempMin: Double,
        tempMax: Double,
        pressure: Int,
        humidity: Int,
        visibility: Int? = nil,
        windSpeed: Double,
        windDeg: Int,
        clouds: Int,
        description: String,
        icon: String,
        condition: WeatherCondition
    ) {
        self.temperature = temperature
        self.feelsLike = feelsLike
        self.tempMin = tempMin
        self.tempMax = tempMax
        self.pressure = pressure
        self.humidity = humidity
        self.visibility = visibility
        self.windSpeed = windSpeed
        self.windDeg = windDeg
        self.clouds = clouds
        self.description = description
        self.icon = icon
        self.condition = condition
    }
}

public enum WeatherCondition: String, Codable, Sendable {
    case clear = "Clear"
    case clouds = "Clouds"
    case rain = "Rain"
    case drizzle = "Drizzle"
    case thunderstorm = "Thunderstorm"
    case snow = "Snow"
    case mist = "Mist"
    case smoke = "Smoke"
    case haze = "Haze"
    case dust = "Dust"
    case fog = "Fog"
    case sand = "Sand"
    case ash = "Ash"
    case squall = "Squall"
    case tornado = "Tornado"
    
    public var systemImageName: String {
        switch self {
        case .clear:
            return "sun.max.fill"
        case .clouds:
            return "cloud.fill"
        case .rain:
            return "cloud.rain.fill"
        case .drizzle:
            return "cloud.drizzle.fill"
        case .thunderstorm:
            return "cloud.bolt.rain.fill"
        case .snow:
            return "cloud.snow.fill"
        case .mist, .smoke, .haze, .dust, .fog, .sand, .ash:
            return "cloud.fog.fill"
        case .squall:
            return "wind"
        case .tornado:
            return "tornado"
        }
    }
}

public struct Location: Codable, Equatable, Sendable {
    public let name: String
    public let lat: Double
    public let lon: Double
    public let country: String?
    public let state: String?
    
    public init(name: String, lat: Double, lon: Double, country: String? = nil, state: String? = nil) {
        self.name = name
        self.lat = lat
        self.lon = lon
        self.country = country
        self.state = state
    }
}

public struct Forecast: Codable, Equatable, Sendable {
    public let date: Date
    public let weather: Weather
    public let pop: Double?
    
    public init(date: Date, weather: Weather, pop: Double? = nil) {
        self.date = date
        self.weather = weather
        self.pop = pop
    }
}

public struct WeatherResponse: Codable, Equatable, Sendable {
    public let location: Location
    public let current: Weather
    public let hourly: [Forecast]
    public let daily: [Forecast]
    
    public init(location: Location, current: Weather, hourly: [Forecast], daily: [Forecast]) {
        self.location = location
        self.current = current
        self.hourly = hourly
        self.daily = daily
    }
}