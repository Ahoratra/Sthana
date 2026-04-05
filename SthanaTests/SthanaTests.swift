//
//  SthanaTests.swift
//  SthanaTests
//
//  Created by Sudheendra K Kaanugovi on 4/4/26.
//

import Foundation
import Testing

@testable import Sthana

// MARK: - Data Model Tests

struct TZoneDataTests {

    @Test func encodesToJSON() throws {
        let tz = TZoneData(
            dstOffset: 3600,
            rawOffset: 0,
            totalOffset: 3600,
            timeZoneId: "Europe/London",
            timeZoneName: "BST"
        )

        let data = try JSONEncoder().encode(tz)
        let decoded = try JSONDecoder().decode(TZoneData.self, from: data)

        #expect(decoded.dstOffset == 3600)
        #expect(decoded.rawOffset == 0)
        #expect(decoded.totalOffset == 3600)
        #expect(decoded.timeZoneId == "Europe/London")
        #expect(decoded.timeZoneName == "BST")
    }

    @Test func roundTripsAllFields() throws {
        let original = TZoneData(
            dstOffset: 0,
            rawOffset: 32400,
            totalOffset: 32400,
            timeZoneId: "Asia/Tokyo",
            timeZoneName: "JST"
        )

        let json = try JSONEncoder().encode(original)
        let restored = try JSONDecoder().decode(TZoneData.self, from: json)

        #expect(restored.dstOffset == original.dstOffset)
        #expect(restored.rawOffset == original.rawOffset)
        #expect(restored.totalOffset == original.totalOffset)
        #expect(restored.timeZoneId == original.timeZoneId)
        #expect(restored.timeZoneName == original.timeZoneName)
    }

    @Test func handlesNegativeOffsets() throws {
        let tz = TZoneData(
            dstOffset: 0,
            rawOffset: -18000,
            totalOffset: -18000,
            timeZoneId: "America/New_York",
            timeZoneName: "EST"
        )

        let data = try JSONEncoder().encode(tz)
        let decoded = try JSONDecoder().decode(TZoneData.self, from: data)

        #expect(decoded.rawOffset == -18000)
        #expect(decoded.totalOffset == -18000)
    }

    @Test func handlesEmptyTimezoneName() throws {
        let tz = TZoneData(
            dstOffset: 0,
            rawOffset: 0,
            totalOffset: 0,
            timeZoneId: "UTC",
            timeZoneName: ""
        )

        let data = try JSONEncoder().encode(tz)
        let decoded = try JSONDecoder().decode(TZoneData.self, from: data)

        #expect(decoded.timeZoneName == "")
    }
}

struct LocationResultTests {

    @Test func encodesWithoutTimezone() throws {
        let result = LocationResult(
            id: "test-id",
            name: "Tokyo, Japan",
            latitude: 35.6762,
            longitude: 139.6503
        )

        let data = try JSONEncoder().encode(result)
        let decoded = try JSONDecoder().decode(LocationResult.self, from: data)

        #expect(decoded.id == "test-id")
        #expect(decoded.name == "Tokyo, Japan")
        #expect(decoded.latitude == 35.6762)
        #expect(decoded.longitude == 139.6503)
        #expect(decoded.timezone == nil)
    }

    @Test func encodesWithTimezone() throws {
        let tz = TZoneData(
            dstOffset: 0,
            rawOffset: 19800,
            totalOffset: 19800,
            timeZoneId: "Asia/Kolkata",
            timeZoneName: "IST"
        )
        var result = LocationResult(
            id: "mumbai-1",
            name: "Mumbai, India",
            latitude: 19.0760,
            longitude: 72.8777
        )
        result.timezone = tz

        let data = try JSONEncoder().encode(result)
        let decoded = try JSONDecoder().decode(LocationResult.self, from: data)

        #expect(decoded.timezone != nil)
        #expect(decoded.timezone?.timeZoneId == "Asia/Kolkata")
        #expect(decoded.timezone?.totalOffset == 19800)
    }

    @Test func identifiableConformance() {
        let result = LocationResult(
            id: "unique-123",
            name: "Test",
            latitude: 0,
            longitude: 0
        )
        #expect(result.id == "unique-123")
    }

    @Test func coordinatePrecision() throws {
        let result = LocationResult(
            id: "precise",
            name: "Precise Location",
            latitude: 51.507351,
            longitude: -0.127758
        )

        let data = try JSONEncoder().encode(result)
        let decoded = try JSONDecoder().decode(LocationResult.self, from: data)

        #expect(abs(decoded.latitude - 51.507351) < 0.000001)
        #expect(abs(decoded.longitude - (-0.127758)) < 0.000001)
    }

    @Test func timezoneIsOptionalInJSON() throws {
        // Verify timezone field is omitted when nil (not set to null)
        let result = LocationResult(
            id: "no-tz",
            name: "No Timezone",
            latitude: 0,
            longitude: 0
        )

        let data = try JSONEncoder().encode(result)
        let jsonString = String(data: data, encoding: .utf8)!

        // timezone should not appear in output at all when nil
        #expect(!jsonString.contains("timezone"))
    }
}

// MARK: - Port Validation Tests (Pure Logic — No Server Interaction)

@MainActor
struct PortValidationTests {

    @Test func validPortBoundaries() {
        let context = AppContext.shared

        context.portText = "1024"
        #expect(context.isPortValid)

        context.portText = "65535"
        #expect(context.isPortValid)
    }

    @Test func validPortsInCommonRange() {
        let context = AppContext.shared

        for portStr in ["3000", "8080", "8081", "9090", "49152"] {
            context.portText = portStr
            #expect(context.isPortValid, "Port \(portStr) should be valid")
        }
    }

    @Test func invalidPortBelowRange() {
        let context = AppContext.shared

        for portStr in ["0", "1", "80", "443", "1023"] {
            context.portText = portStr
            #expect(!context.isPortValid, "Port \(portStr) should be invalid")
        }
    }

    @Test func invalidPortAboveRange() {
        let context = AppContext.shared

        context.portText = "65536"
        #expect(!context.isPortValid)

        context.portText = "99999"
        #expect(!context.isPortValid)
    }

    @Test func invalidPortNonNumeric() {
        let context = AppContext.shared

        for input in ["abc", "", "80.5", "-1", "8080abc", " 8080"] {
            context.portText = input
            #expect(!context.isPortValid, "Input '\(input)' should be invalid")
        }
    }

    @Test func portTextSyncsWhenPortSet() {
        let context = AppContext.shared
        let original = context.port

        context.port = 4000
        #expect(context.portText == "4000")

        // Restore
        context.port = original
    }

    @Test func portPersistedToUserDefaults() {
        let context = AppContext.shared
        let original = context.port

        context.port = 12345
        let saved = UserDefaults.standard.integer(forKey: "serverPort")
        #expect(saved == 12345)

        // Restore
        context.port = original
    }

    @Test func portChangedIsTrueWhenNotRunning() {
        let context = AppContext.shared
        // When server is not running, currentPort is nil
        // A valid port should count as "changed" since nil != somePort
        let wasRunning = context.isServerRunning
        if !wasRunning {
            context.portText = "9090"
            #expect(context.portChanged)
        }
    }
}

// MARK: - JSON API Contract Tests

struct APIContractTests {

    @Test func locationResultJSONKeys() throws {
        let result = LocationResult(
            id: "test",
            name: "Test City",
            latitude: 10.0,
            longitude: 20.0
        )

        let data = try JSONEncoder().encode(result)
        let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]

        #expect(json.keys.contains("id"))
        #expect(json.keys.contains("name"))
        #expect(json.keys.contains("latitude"))
        #expect(json.keys.contains("longitude"))
    }

    @Test func tzoneDataJSONKeys() throws {
        let tz = TZoneData(
            dstOffset: 0,
            rawOffset: 3600,
            totalOffset: 3600,
            timeZoneId: "Europe/Paris",
            timeZoneName: "CET"
        )

        let data = try JSONEncoder().encode(tz)
        let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]

        #expect(json.keys.contains("dstOffset"))
        #expect(json.keys.contains("rawOffset"))
        #expect(json.keys.contains("totalOffset"))
        #expect(json.keys.contains("timeZoneId"))
        #expect(json.keys.contains("timeZoneName"))
    }

    @Test func locationResultArrayEncoding() throws {
        let results = [
            LocationResult(id: "1", name: "A", latitude: 0, longitude: 0),
            LocationResult(id: "2", name: "B", latitude: 1, longitude: 1),
        ]

        let data = try JSONEncoder().encode(results)
        let array = try JSONSerialization.jsonObject(with: data) as! [[String: Any]]

        #expect(array.count == 2)
        #expect(array[0]["id"] as? String == "1")
        #expect(array[1]["id"] as? String == "2")
    }

    @Test func emptyArrayEncoding() throws {
        let results: [LocationResult] = []
        let data = try JSONEncoder().encode(results)
        let json = String(data: data, encoding: .utf8)
        #expect(json == "[]")
    }
}
