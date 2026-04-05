<p align="center">
  <img src="branding/Sthana.png" width="128" alt="Sthana App Icon" />
</p>

<h1 align="center">Sthana</h1>

<p align="center">
  <em>A lightweight macOS menu-bar app that runs a local MapKit location search &amp; timezone server.</em>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS_26%2B-blue?style=flat-square" />
  <img src="https://img.shields.io/badge/swift-6.2-orange?style=flat-square" />
  <img src="https://img.shields.io/badge/license-MIT-green?style=flat-square" />
</p>

<p align="center">
  <img src="screenshot.png" width="340" alt="Sthana menu-bar panel" />
</p>

---

## What is Sthana?

**Sthana** (Sanskrit: स्थान — *place, location*) is a macOS menu-bar application that spins up a local HTTP server powered by [FlyingFox](https://github.com/swhitty/FlyingFox) and Apple's MapKit. It provides REST API endpoints for:

- **Location search** — search for places by name and get coordinates
- **Timezone lookup** — get timezone data (DST offset, raw offset, timezone ID) for any coordinate
- **Health check** — verify the server is alive

Perfect for local development workflows, companion mobile/web apps, or any tool that needs geocoding without external API keys.

## Features

- 🗺 **MapKit-powered search** — uses Apple's global location database, no API key needed
- 🕐 **Timezone resolution** — full DST-aware timezone data for any coordinate
- ⚡ **FlyingFox server** — fast, lightweight Swift HTTP server
- 🎛 **Configurable port** — change the port from the menu-bar panel (persisted across restarts)
- 📊 **Live status** — see server status, current port, and uptime at a glance
- 🌐 **CORS-enabled** — ready for browser-based clients out of the box
- 🎨 **Premium UI** — glassmorphism control panel with animated status indicators
- 💾 **Zero database dependency** — no external database, no disk storage, no setup

## How It Works

Sthana has **no database, no external API, and no configuration files**. It leverages Apple's MapKit framework, which loads geographic and timezone data directly from macOS's built-in location services into RAM. Every search query is resolved in-memory by the operating system — there is nothing to install, provision, or maintain.

This means:
- **No API keys** — unlike Google Maps or Mapbox, there's nothing to sign up for
- **No rate limits** — queries are resolved locally on your machine
- **No network dependency for data** — the location database ships with macOS (network is only used by MapKit internally for up-to-date results)
- **Instant cold start** — the server is ready to serve requests the moment it launches

## Requirements

- macOS 26.0+
- Xcode 26.0+
- Swift 6.2+

## Build & Run

1. Clone the repository:
   ```bash
   git clone https://github.com/your-username/Sthana.git
   cd Sthana
   ```

2. Open in Xcode:
   ```bash
   open Sthana.xcodeproj
   ```

3. Build and run (**⌘R**). The app appears as a location icon in your menu bar.

## API Endpoints

The server defaults to port **8081** (configurable in the menu-bar panel).

### `GET /search`

Search for locations by name.

| Parameter | Type   | Required | Description |
|-----------|--------|----------|-------------|
| `q`       | String | ✅       | Search query (e.g., "Tokyo", "Central Park") |
| `ts`      | Double | ❌       | Unix timestamp — if provided, timezone data is included in results |

**Example:**
```bash
curl "http://localhost:8081/search?q=London&ts=1712188800"
```

**Response:**
```json
[
  {
    "id": "...",
    "name": "London, England, United Kingdom",
    "latitude": 51.5074,
    "longitude": -0.1278,
    "timezone": {
      "dstOffset": 3600,
      "rawOffset": 0,
      "totalOffset": 3600,
      "timeZoneId": "Europe/London",
      "timeZoneName": "BST"
    }
  }
]
```

### `GET /timezone`

Look up timezone data for a specific coordinate.

| Parameter   | Type   | Required | Description |
|-------------|--------|----------|-------------|
| `lat`       | Double | ✅       | Latitude |
| `lon`       | Double | ✅       | Longitude |
| `timestamp` | Double | ✅       | Unix timestamp (for DST calculation) |

**Example:**
```bash
curl "http://localhost:8081/timezone?lat=35.6762&lon=139.6503&timestamp=1712188800"
```

**Response:**
```json
{
  "dstOffset": 0,
  "rawOffset": 32400,
  "totalOffset": 32400,
  "timeZoneId": "Asia/Tokyo",
  "timeZoneName": "JST"
}
```

### `GET /health`

Returns the current Unix timestamp as a health check.

```bash
curl "http://localhost:8081/health"
# → 1712188800.123456
```

## Architecture

```
Sthana/
├── SthanaApp.swift          # App entry point, MenuBarExtra setup
├── AppContext.swift          # Server lifecycle, route handlers, MapKit logic
├── ServerControlView.swift  # Premium menu-bar control panel UI
├── LocationService.swift    # Data models (LocationResult, TZoneData)
└── ContentView.swift        # About view (future use)
```

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- [FlyingFox](https://github.com/swhitty/FlyingFox) — lightweight Swift HTTP server by Simon Whitty
- Apple MapKit — for location search and timezone data
