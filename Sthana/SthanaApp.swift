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
        // Window-style MenuBarExtra for rich SwiftUI content
        MenuBarExtra("Sthana", systemImage: "mappin.and.ellipse.circle.fill") {
            ServerControlView(context: context)
        }
        .menuBarExtraStyle(.window)
    }
}
