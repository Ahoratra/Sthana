import Combine
import FlyingFox
import Foundation
import MapKit

// Helper function to add CORS headers
func corsHeaders() -> HTTPHeaders {
    return [
        HTTPHeader("Access-Control-Allow-Origin"): "*",  // Or specify your frontend URL: "http://localhost:3000"
        HTTPHeader("Access-Control-Allow-Methods"):
            "GET, POST, PUT, DELETE, OPTIONS",
        HTTPHeader("Access-Control-Allow-Headers"):
            "Content-Type, Authorization",
        HTTPHeader("Access-Control-Max-Age"): "86400",  // 24 hours
    ]
}

@MainActor
class AppContext: ObservableObject {

    static let shared = AppContext()
    private init() {}

    let server = HTTPServer(port: 8081)
    @Published var isServerRunning = false

    func startServer() {
        Task {
            // --- /search endpoint ---
            await server.appendRoute("GET /search") { request in
                guard let query = request.query["q"] else {
                    return HTTPResponse(statusCode: .badRequest)
                }
                let timestamp = Double(request.query["ts"] ?? "")

                do {
                    // We await the MainActor method. The [LocationResult] returned
                    // is Sendable, so it can safely enter this nonisolated closure.
                    let results = try await self.performModernSearch(
                        query: query,
                        timestamp: timestamp
                    )
                    let data = try JSONEncoder().encode(results)
                    var response = HTTPResponse(statusCode: .ok, body: data)
                    response.headers = await corsHeaders()
                    return response
                } catch {
                    var response = HTTPResponse(
                        statusCode: .internalServerError
                    )
                    response.headers = await corsHeaders()
                    return response
                }
            }

            // --- /timezone endpoint ---
            await server.appendRoute("GET /timezone") { request in
                guard let lat = Double(request.query["lat"] ?? ""),
                    let lon = Double(request.query["lon"] ?? ""),
                    let ts = Double(request.query["timestamp"] ?? "")
                else {
                    var response = HTTPResponse(statusCode: .badRequest)
                    response.headers = await corsHeaders()
                    return response
                }

                do {
                    let tzRequest = MKLocalSearch.Request()
                    tzRequest.naturalLanguageQuery = "\(lat), \(lon)"
                    let tzSearch = MKLocalSearch(request: tzRequest)
                    let tzResponse = try await tzSearch.start()

                    if let tz = tzResponse.mapItems.first?.timeZone {
                        // formatTZoneData is @MainActor, so we jump to main and back
                        let tzData = await self.formatTZoneData(
                            tz: tz,
                            timestamp: ts
                        )
                        // FIX: Use the nonisolated helper to encode
                        let encoder = JSONEncoder()
                        let body = try encoder.encode(tzData)
                        var response = HTTPResponse(statusCode: .ok, body: body)
                        response.headers = await corsHeaders()
                        return response
                    } else {
                        var response = HTTPResponse(statusCode: .notFound)
                        response.headers = await corsHeaders()
                        return response
                    }
                } catch {
                    var response = HTTPResponse(
                        statusCode: .internalServerError
                    )
                    response.headers = await corsHeaders()
                    return response
                }
            }

            await server.appendRoute("GET /health") { request in
                var response = HTTPResponse(
                    statusCode: .ok,
                    body: "\(Date().timeIntervalSince1970)".data(using: .utf8)!
                )
                response.headers = await corsHeaders()
                return response
            }

            await server.appendRoute("OPTIONS *") { request in
                var response = HTTPResponse(statusCode: .ok)
                response.headers = await corsHeaders()
                return response
            }

            // Start the server
            do {
                try await server.run()  // Use .run() for modern FlyingFox
                await MainActor.run { self.isServerRunning = true }
            } catch {
                await MainActor.run { self.isServerRunning = false }
            }
        }
    }

    // Inherits @MainActor from class
    private func performModernSearch(query: String, timestamp: Double?)
        async throws -> [LocationResult]
    {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query

        // 1. Tell Apple to look for both Cities (Address) and Businesses (POI)
        request.resultTypes = [.address, .pointOfInterest]

        // 2. Set a Global Region hint (Center of the world, max span)
        // This prevents Apple from biasing results toward your current city.
        request.region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 0, longitude: 0),
            span: MKCoordinateSpan(latitudeDelta: 180, longitudeDelta: 360)
        )

        let response = try await MKLocalSearch(request: request).start()

        var finalResults: [LocationResult] = []
        for item in response.mapItems {
            let coord = item.location.coordinate
            var result = LocationResult(
                id: item.identifier?.rawValue ?? UUID().uuidString,
                name: item.addressRepresentations?.cityWithContext(.full)
                    ?? "Unknown",
                latitude: coord.latitude,
                longitude: coord.longitude
            )

            if let ts = timestamp {
                if let tz = item.timeZone {
                    result.timezone = formatTZoneData(tz: tz, timestamp: ts)
                } else {
                    // Fallback search for TimeZone
                    let tzReq = MKLocalSearch.Request()
                    tzReq.naturalLanguageQuery =
                        "\(coord.latitude), \(coord.longitude)"
                    if let tzRes = try? await MKLocalSearch(request: tzReq)
                        .start(),
                        let fbTZ = tzRes.mapItems.first?.timeZone
                    {
                        result.timezone = formatTZoneData(
                            tz: fbTZ,
                            timestamp: ts
                        )
                    }
                }
            }
            finalResults.append(result)
        }
        return finalResults
    }

    private func formatTZoneData(tz: TimeZone, timestamp: Double) -> TZoneData {
        let date = Date(timeIntervalSince1970: timestamp)

        // This returns 3600 if DST is active at that 'date', or 0 if not.
        let dstOffset = Int(tz.daylightSavingTimeOffset(for: date))

        // This returns the final offset (Raw + DST combined)
        let totalOffset = tz.secondsFromGMT(for: date)

        let rawOffset = totalOffset - dstOffset

        return TZoneData(
            dstOffset: dstOffset,
            rawOffset: rawOffset,
            totalOffset: totalOffset,
            timeZoneId: tz.identifier,
            timeZoneName: tz.abbreviation(for: date) ?? ""
        )
    }

    func stopServer() async {
        await server.stop()
        isServerRunning = false
    }
}
