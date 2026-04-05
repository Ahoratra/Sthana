//
//  LocationService.swift
//  Sthana
//
//  Created by Sudheendra K Kaanugovi on 4/4/26.
//

import Foundation
import MapKit

nonisolated struct TZoneData: Codable, Sendable {
    let dstOffset: Int
    let rawOffset: Int
    let totalOffset: Int
    let timeZoneId: String
    let timeZoneName: String
}

nonisolated struct LocationResult: Codable, Identifiable, Sendable {
    let id: String
    let name: String
    let latitude: Double
    let longitude: Double
    var timezone: TZoneData?
}
