import Combine
import FlyingFox
import Foundation
import MapKit
import SwiftUI

// MARK: - Constants

private enum ServerDefaults {
    static let port: UInt16 = 8081
    static let portKey = "serverPort"
    static let portRange: ClosedRange<UInt16> = 1024...65535
}

// MARK: - CORS

private func corsHeaders() -> HTTPHeaders {
    [
        HTTPHeader("Access-Control-Allow-Origin"): "*",
        HTTPHeader("Access-Control-Allow-Methods"): "GET, POST, PUT, DELETE, OPTIONS",
        HTTPHeader("Access-Control-Allow-Headers"): "Content-Type, Authorization",
        HTTPHeader("Access-Control-Max-Age"): "86400",
    ]
}

// MARK: - AppContext

@MainActor
final class AppContext: ObservableObject {

    static let shared = AppContext()

    private init() {
        let saved = UserDefaults.standard.integer(forKey: ServerDefaults.portKey)
        let initialPort = saved > 0 ? UInt16(saved) : ServerDefaults.port
        self.port = initialPort
        self.portText = "\(initialPort)"
        self.server = HTTPServer(port: initialPort)
    }

    // MARK: Server State

    private(set) var server: HTTPServer
    private var serverTask: Task<Void, Never>?

    @Published private(set) var isServerRunning = false
    @Published private(set) var currentPort: UInt16?
    @Published private(set) var startedAt: Date?
    @Published private(set) var statusMessage: String = "Idle"

    // MARK: Port Configuration

    @Published var port: UInt16 {
        didSet {
            UserDefaults.standard.set(Int(port), forKey: ServerDefaults.portKey)
            portText = "\(port)"
        }
    }
    @Published var portText: String = "\(ServerDefaults.port)"

    var portChanged: Bool {
        guard let p = UInt16(portText), ServerDefaults.portRange.contains(p) else {
            return false
        }
        return p != currentPort
    }

    var isPortValid: Bool {
        guard let p = UInt16(portText) else { return false }
        return ServerDefaults.portRange.contains(p)
    }

    // MARK: - Server Lifecycle

    func startServer() {
        guard !isServerRunning else { return }
        statusMessage = "Starting…"

        if let p = UInt16(portText), ServerDefaults.portRange.contains(p) {
            port = p
        }

        server = HTTPServer(port: port)
        registerRoutes()

        let boundPort = port
        serverTask = Task {
            do {
                self.isServerRunning = true
                self.currentPort = boundPort
                self.startedAt = Date()
                self.statusMessage = "Online — port \(boundPort)"
                try await server.run()
            } catch is CancellationError {
                // Expected cancellation from stopServer()
            } catch {
                self.statusMessage = "Error: \(error.localizedDescription)"
            }
            self.isServerRunning = false
            self.currentPort = nil
            self.startedAt = nil
            if self.statusMessage.hasPrefix("Online") {
                self.statusMessage = "Stopped"
            }
        }
    }

    func stopServer() {
        guard isServerRunning else { return }
        statusMessage = "Stopping…"
        serverTask?.cancel()
        serverTask = nil
        Task {
            await server.stop()
        }
    }

    func restartServer() {
        let wasRunning = isServerRunning
        stopServer()

        Task {
            if wasRunning {
                try? await Task.sleep(for: .milliseconds(300))
            }
            self.startServer()
        }
    }

    // MARK: - Route Registration

    private func registerRoutes() {
        Task {
            await server.appendRoute("GET /search") { request in
                guard let query = request.query["q"] else {
                    return HTTPResponse(statusCode: .badRequest)
                }
                let timestamp = Double(request.query["ts"] ?? "")

                do {
                    let results = try await self.performModernSearch(
                        query: query,
                        timestamp: timestamp
                    )
                    let data = try JSONEncoder().encode(results)
                    var response = HTTPResponse(statusCode: .ok, body: data)
                    response.headers = await corsHeaders()
                    return response
                } catch {
                    var response = HTTPResponse(statusCode: .internalServerError)
                    response.headers = await corsHeaders()
                    return response
                }
            }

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
                        let tzData = await self.formatTZoneData(tz: tz, timestamp: ts)
                        let body = try JSONEncoder().encode(tzData)
                        var response = HTTPResponse(statusCode: .ok, body: body)
                        response.headers = await corsHeaders()
                        return response
                    } else {
                        var response = HTTPResponse(statusCode: .notFound)
                        response.headers = await corsHeaders()
                        return response
                    }
                } catch {
                    var response = HTTPResponse(statusCode: .internalServerError)
                    response.headers = await corsHeaders()
                    return response
                }
            }

            await server.appendRoute("GET /health") { _ in
                let body = Data("\(Date().timeIntervalSince1970)".utf8)
                var response = HTTPResponse(statusCode: .ok, body: body)
                response.headers = await corsHeaders()
                return response
            }

            await server.appendRoute("OPTIONS *") { _ in
                var response = HTTPResponse(statusCode: .ok)
                response.headers = await corsHeaders()
                return response
            }
        }
    }

    // MARK: - Search

    private func performModernSearch(query: String, timestamp: Double?)
        async throws -> [LocationResult]
    {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.resultTypes = [.address, .pointOfInterest]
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
                name: item.addressRepresentations?.cityWithContext(.full) ?? "Unknown",
                latitude: coord.latitude,
                longitude: coord.longitude
            )

            if let ts = timestamp {
                if let tz = item.timeZone {
                    result.timezone = formatTZoneData(tz: tz, timestamp: ts)
                } else {
                    let tzReq = MKLocalSearch.Request()
                    tzReq.naturalLanguageQuery = "\(coord.latitude), \(coord.longitude)"
                    if let tzRes = try? await MKLocalSearch(request: tzReq).start(),
                       let fbTZ = tzRes.mapItems.first?.timeZone
                    {
                        result.timezone = formatTZoneData(tz: fbTZ, timestamp: ts)
                    }
                }
            }
            finalResults.append(result)
        }
        return finalResults
    }

    // MARK: - Timezone Formatting

    private func formatTZoneData(tz: TimeZone, timestamp: Double) -> TZoneData {
        let date = Date(timeIntervalSince1970: timestamp)
        let dstOffset = Int(tz.daylightSavingTimeOffset(for: date))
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
}
