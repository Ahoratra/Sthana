//
//  ServerControlView.swift
//  Sthana
//
//  Premium menu-bar control panel for the MapKit location server.
//

import SwiftUI

// MARK: - Main Control View

struct ServerControlView: View {
    @ObservedObject var context: AppContext

    @State private var showEndpoints = false
    @State private var pulseAnimation = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerSection

            Divider()
                .padding(.horizontal, 16)

            // Status Card
            statusCard
                .padding(.horizontal, 16)
                .padding(.top, 14)

            // Port Configuration
            portSection
                .padding(.horizontal, 16)
                .padding(.top, 12)

            // Endpoints
            endpointSection
                .padding(.horizontal, 16)
                .padding(.top, 12)

            Divider()
                .padding(.horizontal, 16)
                .padding(.top, 14)

            // Actions
            actionButtons
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 14)
        }
        .frame(width: 320)
        .onAppear {
            pulseAnimation = context.isServerRunning
        }
        .onChange(of: context.isServerRunning) { _, running in
            withAnimation(.easeInOut(duration: 0.3)) {
                pulseAnimation = running
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 36, height: 36)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 1) {
                Text("Sthana")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))

                Text("MapKit Location Server")
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.tertiary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.quaternary.opacity(0.5), in: Capsule())
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }

    // MARK: - Status Card

    private var statusCard: some View {
        HStack(spacing: 12) {
            // Animated status indicator
            ZStack {
                // Outer pulse ring
                Circle()
                    .fill(statusColor.opacity(0.2))
                    .frame(width: 32, height: 32)
                    .scaleEffect(pulseAnimation ? 1.2 : 1.0)
                    .opacity(pulseAnimation ? 0.0 : 0.6)
                    .animation(
                        pulseAnimation
                            ? .easeInOut(duration: 1.5).repeatForever(autoreverses: true)
                            : .default,
                        value: pulseAnimation
                    )

                // Inner glow
                Circle()
                    .fill(statusColor.opacity(0.3))
                    .frame(width: 24, height: 24)

                // Core dot
                Circle()
                    .fill(statusColor)
                    .frame(width: 12, height: 12)
                    .shadow(color: statusColor.opacity(0.6), radius: 4)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(context.isServerRunning ? "Server Online" : "Server Offline")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(context.isServerRunning ? .primary : .secondary)

                if let port = context.currentPort {
                    Text(verbatim: "Listening on port \(port)")
                        .font(.system(size: 11, weight: .regular, design: .monospaced))
                        .foregroundStyle(.secondary)
                } else {
                    Text(context.statusMessage)
                        .font(.system(size: 11, weight: .regular, design: .rounded))
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            if let started = context.startedAt {
                VStack(alignment: .trailing, spacing: 2) {
                    Text("UPTIME")
                        .font(.system(size: 8, weight: .bold, design: .rounded))
                        .foregroundStyle(.tertiary)

                    Text(started, style: .relative)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(12)
        .background {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(
                            statusColor.opacity(context.isServerRunning ? 0.3 : 0.1),
                            lineWidth: 1
                        )
                }
        }
    }

    // MARK: - Port Section

    private var portSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("PORT CONFIGURATION")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(.tertiary)

            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "network")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)

                    TextField("Port", text: $context.portText)
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                        .textFieldStyle(.plain)
                        .frame(width: 60)
                        .onSubmit {
                            if context.isPortValid {
                                context.restartServer()
                            }
                        }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(.quaternary.opacity(0.5))
                        .overlay {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(
                                    !context.isPortValid && !context.portText.isEmpty
                                        ? Color.red.opacity(0.5)
                                        : Color.clear,
                                    lineWidth: 1
                                )
                        }
                }

                if context.portChanged && context.isPortValid {
                    Button {
                        context.restartServer()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 10, weight: .semibold))
                            Text("Apply")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.accentColor.opacity(0.15))
                        }
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.accentColor)
                    .transition(.scale.combined(with: .opacity))
                }

                Spacer()

                if !context.isPortValid && !context.portText.isEmpty {
                    Text("1024 – 65535")
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(.red.opacity(0.8))
                }
            }
            .animation(.spring(duration: 0.3), value: context.portChanged)
        }
    }

    // MARK: - Endpoints Section

    private var endpointSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.spring(duration: 0.25)) {
                    showEndpoints.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Text("API ENDPOINTS")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(.tertiary)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(showEndpoints ? 90 : 0))
                }
            }
            .buttonStyle(.plain)

            if showEndpoints {
                VStack(spacing: 6) {
                    endpointRow(method: "GET", path: "/search", description: "Location search")
                    endpointRow(method: "GET", path: "/timezone", description: "Timezone lookup")
                    endpointRow(method: "GET", path: "/health", description: "Health check")
                }
                .padding(.top, 8)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private func endpointRow(method: String, path: String, description: String) -> some View {
        HStack(spacing: 8) {
            Text(method)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(.white)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(Color.accentColor.opacity(0.8), in: RoundedRectangle(cornerRadius: 3, style: .continuous))

            Text(path)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.primary)

            Text(description)
                .font(.system(size: 10, weight: .regular, design: .rounded))
                .foregroundStyle(.tertiary)

            Spacer()
        }
        .padding(.vertical, 3)
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: 8) {
            // Start / Stop toggle
            Button {
                if context.isServerRunning {
                    context.stopServer()
                } else {
                    context.startServer()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: context.isServerRunning ? "stop.fill" : "play.fill")
                        .font(.system(size: 10, weight: .bold))

                    Text(context.isServerRunning ? "Stop Server" : "Start Server")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(context.isServerRunning
                              ? Color.red.opacity(0.12)
                              : Color.green.opacity(0.12))
                }
                .foregroundStyle(context.isServerRunning ? .red : .green)
            }
            .buttonStyle(.plain)

            // Quit
            Button {
                context.stopServer()
                Task {
                    try? await Task.sleep(for: .milliseconds(300))
                    NSApplication.shared.terminate(nil)
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "power")
                        .font(.system(size: 10, weight: .bold))
                    Text("Quit")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(.quaternary.opacity(0.5))
                }
                .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .keyboardShortcut("q")
        }
    }

    // MARK: - Helpers

    private var statusColor: Color {
        context.isServerRunning ? .green : .red
    }
}

#Preview {
    ServerControlView(context: AppContext.shared)
        .frame(width: 320)
}
