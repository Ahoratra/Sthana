//
//  ContentView.swift
//  Sthana
//
//  Created by Sudheendra K Kaanugovi on 4/4/26.
//

import SwiftUI

/// A minimal About view — not used by the menu-bar app directly,
/// but kept for potential "About Sthana" window in the future.
struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            Text("Sthana")
                .font(.system(size: 20, weight: .bold, design: .rounded))

            Text("MapKit Location Server for macOS")
                .font(.system(size: 12, weight: .regular, design: .rounded))
                .foregroundStyle(.secondary)

            Text("v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(.tertiary)
        }
        .padding(30)
    }
}

#Preview {
    ContentView()
}
