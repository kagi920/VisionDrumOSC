import SwiftUI

struct SettingsPanel: View {
    @EnvironmentObject private var model: DrumKitModel
    @State private var portText: String = ""
    @State private var portError: String? = nil

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        NavigationStack {
            List {
                // Connection Section
                Section("Network") {
                    HStack {
                        Label("Status", systemImage: model.isConnected ? "wifi" : "wifi.slash")
                            .foregroundStyle(model.isConnected ? .green : .secondary)
                        Spacer()
                        Text(model.isConnected ? "Listening" : "Offline")
                            .foregroundStyle(model.isConnected ? .green : .secondary)
                            .font(.caption)
                    }

                    if let err = model.connectionError {
                        Label(err, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                            .font(.caption)
                    }

                    HStack {
                        TextField("UDP Port", text: $portText)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(maxWidth: 120)
                            .onAppear { portText = "\(model.port)" }

                        Button("Apply") {
                            applyPort()
                        }
                        .buttonStyle(.bordered)
                        .disabled(portText == "\(model.port)")
                    }

                    if let err = portError {
                        Text(err).foregroundStyle(.red).font(.caption)
                    }
                }

                // Last Hit Section
                Section("Last Hit") {
                    HStack {
                        Image(systemName: "waveform")
                        Text(model.lastHit)
                            .font(.system(.body, design: .monospaced))
                        Spacer()
                    }
                }

                // Pad Grid Section
                Section("Pads") {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(model.pads) { pad in
                            PadIndicator(pad: pad)
                        }
                    }
                    .padding(.vertical, 6)
                }

                // OSC Addresses Section
                Section("OSC Addresses  (port \(model.port))") {
                    ForEach(model.pads) { pad in
                        HStack {
                            Circle()
                                .fill(pad.baseColor)
                                .frame(width: 10, height: 10)
                            Text(pad.name)
                                .frame(width: 70, alignment: .leading)
                                .font(.caption)
                            Text(pad.oscAddress)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("VisionDrumOSC")
            .navigationBarTitleDisplayMode(.inline)
        }
        .frame(minWidth: 320, minHeight: 520)
    }

    private func applyPort() {
        guard let p = UInt16(portText), p > 1024 else {
            portError = "Enter a valid port (1025–65535)"
            return
        }
        portError = nil
        model.updatePort(p)
    }
}

// MARK: - Pad Indicator

private struct PadIndicator: View {
    let pad: DrumPad

    var body: some View {
        VStack(spacing: 4) {
            Circle()
                .fill(pad.isFlashing ? pad.baseColor : pad.baseColor.opacity(0.25))
                .overlay(
                    Circle().stroke(pad.baseColor.opacity(0.6), lineWidth: 1.5)
                )
                .frame(width: 38, height: 38)
                .scaleEffect(pad.isFlashing ? (1.0 + CGFloat(pad.lastVelocity) * 0.2) : 1.0)
                .animation(.easeOut(duration: 0.15), value: pad.isFlashing)

            Text(pad.name)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}
