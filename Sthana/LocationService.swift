//
//  LocationService.swift
//  Sthana
//
//  Created by Sudheendra K Kaanugovi on 4/4/26.
//

import Foundation
import MapKit

// Ensure these are OUTSIDE of any class and marked Sendable
struct TZoneData: Codable, Sendable {
    let dstOffset: Int
    let rawOffset: Int
    let totalOffset: Int
    let timeZoneId: String
    let timeZoneName: String
}

struct AdministrativeData: Codable, Sendable {
    let country: String?  // e.g., India
    let countryCode: String?  // e.g., IN
    let state: String?  // e.g., Andhra Pradesh (Administrative Area)
    let district: String?  // e.g., Chittoor (Sub-Administrative Area)
    let city: String?  // e.g., Madanapalle (Locality)
    let isoCountryCode: String?
}

struct LocationResult: Codable, Identifiable, Sendable {
    let id: String
    let name: String
    let latitude: Double
    let longitude: Double
    //var admin: AdministrativeData?  // New Field
    var timezone: TZoneData?

    // Standard memberwise init
    init(
        id: String,
        name: String,
        latitude: Double,
        longitude: Double,
      //  admin: AdministrativeData? = nil,
        timezone: TZoneData? = nil
    ) {
        self.id = id
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        // self.admin = admin
        self.timezone = timezone
    }
}

//class LocationService {
//    /// Searches for locations based on a string and returns coordinates
//    func search(query: String) async throws -> [LocationResult] {
//        let request = MKLocalSearch.Request()
//        request.naturalLanguageQuery = query
//
//        // MKLocalSearch works independently of MKMapView
//        let search = MKLocalSearch(request: request)
//        let response = try await search.start()
//
//        return response.mapItems.map { item in
//            // macOS 26.0: Use the direct 'location' property instead of 'placemark'
//            let coordinate = item.location.coordinate
//
//            return LocationResult(
//                name: item.name ?? "Unknown",
//                latitude: coordinate.latitude,
//                longitude: coordinate.longitude
//            )
//        }
//    }
//}
