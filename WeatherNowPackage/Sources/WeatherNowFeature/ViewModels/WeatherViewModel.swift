import Foundation
import SwiftUI
import CoreLocation

@MainActor
public class WeatherViewModel: NSObject, ObservableObject {
    @Published var weatherResponse: WeatherResponse?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let weatherService = WeatherService()
    private let locationManager = CLLocationManager()
    private var hasRequestedLocation = false
    
    override public init() {
        super.init()
        setupLocationManager()
    }
    
    private func setupLocationManager() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyKilometer
    }
    
    func loadWeather() async {
        guard !hasRequestedLocation else { return }
        hasRequestedLocation = true
        
        isLoading = true
        errorMessage = nil
        
        switch locationManager.authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            if let location = locationManager.location {
                await fetchWeather(for: location.coordinate)
            } else {
                locationManager.requestLocation()
            }
        case .denied, .restricted:
            await loadDefaultCity()
        @unknown default:
            await loadDefaultCity()
        }
    }
    
    func refreshWeather() async {
        if let location = locationManager.location {
            await fetchWeather(for: location.coordinate)
        } else if weatherResponse != nil {
            await fetchWeather(for: CLLocationCoordinate2D(
                latitude: weatherResponse!.location.lat,
                longitude: weatherResponse!.location.lon
            ))
        } else {
            await loadDefaultCity()
        }
    }
    
    func searchCity(_ city: String) async {
        guard !city.isEmpty else { return }
        
        isLoading = true
        errorMessage = nil
        
        do {
            weatherResponse = try await weatherService.fetchWeather(for: city)
            errorMessage = nil
        } catch WeatherError.apiKeyMissing {
            errorMessage = "Please add your OpenWeatherMap API key in WeatherService.swift"
        } catch {
            errorMessage = "Failed to load weather for \(city)"
        }
        
        isLoading = false
    }
    
    private func fetchWeather(for coordinate: CLLocationCoordinate2D) async {
        isLoading = true
        errorMessage = nil
        
        do {
            weatherResponse = try await weatherService.fetchWeather(for: coordinate)
            errorMessage = nil
        } catch WeatherError.apiKeyMissing {
            errorMessage = "Please add your OpenWeatherMap API key in WeatherService.swift"
        } catch {
            errorMessage = "Failed to load weather data"
        }
        
        isLoading = false
    }
    
    private func loadDefaultCity() async {
        await searchCity("San Francisco")
    }
}

extension WeatherViewModel: CLLocationManagerDelegate {
    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.first else { return }
        
        Task { @MainActor in
            await fetchWeather(for: location.coordinate)
        }
    }
    
    nonisolated public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            await loadDefaultCity()
        }
    }
    
    nonisolated public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            Task { @MainActor in
                await loadDefaultCity()
            }
        default:
            break
        }
    }
}