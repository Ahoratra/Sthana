//
//  SthanaApp.swift
//  Sthana
//
//  Created by Sudheendra K Kaanugovi on 4/4/26.
//

import SwiftUI

@main
struct SthanaApp: App {
    @StateObject private var context = AppContext.shared
    
    init() {
        AppContext.shared.startServer()
    }

    var body: some Scene {
        // This creates the icon in the top right menu bar
        MenuBarExtra("MapServer", systemImage: "location.north.circle.fill") {
            VStack {
                Text("MapKit Server: \(context.isServerRunning ? "Online" : "Offline")")
                    .font(.caption)
                
                Divider()
                Button("Stop Server") {
                    // Logic to stop if needed
                }
                
                Divider()
                
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .keyboardShortcut("q")
            }
            .padding()
        }
    }
}
