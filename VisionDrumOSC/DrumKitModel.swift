import Foundation
import SwiftUI
import Combine
import simd

struct DrumPad: Identifiable {
    let id: Int
    let oscAddress: String
    let name: String
    let midiNote: Int
    let position: SIMD3<Float>
    let baseColor: Color

    var isFlashing: Bool = false
    var lastVelocity: Float = 1.0
}

@MainActor
final class DrumKitModel: ObservableObject {
    // Settings panel state
    @Published private(set) var pads: [DrumPad] = DrumKitModel.defaultPads
    @Published var port: UInt16 = 9000
    @Published private(set) var lastHit: String = "—"
    @Published private(set) var isConnected: Bool = false
    @Published private(set) var connectionError: String? = nil

    // Avatar system
    @Published private(set) var avatarIndex: Int = 0
    @Published private(set) var hitCount: Int = 0

    // Effect triggers (incremented on each hit for onChange detection)
    @Published private(set) var kickTrigger: Int = 0
    @Published private(set) var snareTrigger: Int = 0
    @Published private(set) var hihatTrigger: Int = 0
    @Published private(set) var rideTrigger: Int = 0

    private let hitsPerAvatar = 7
    private let avatarCount   = 7

    private let receiver = OSCReceiver()
    private var cancellables = Set<AnyCancellable>()

    init() {
        receiver.$isListening
            .receive(on: RunLoop.main)
            .sink { [weak self] value in self?.isConnected = value }
            .store(in: &cancellables)

        receiver.$lastError
            .receive(on: RunLoop.main)
            .sink { [weak self] value in self?.connectionError = value }
            .store(in: &cancellables)

        startListening()
    }

    func startListening() {
        receiver.start(port: port) { [weak self] address, args in
            self?.handle(address: address, args: args)
        }
    }

    func updatePort(_ newPort: UInt16) {
        port = newPort
        receiver.stop()
        startListening()
    }

    // MARK: - Private

    private func handle(address: String, args: [OSCArgument]) {
        let rawVelocity: Float = args.first?.floatValue ?? 100
        let velocity = rawVelocity > 1.0 ? min(rawVelocity / 127.0, 1.0) : rawVelocity

        // Pad flash (settings panel indicator)
        if let index = pads.firstIndex(where: { $0.oscAddress == address }) {
            lastHit = "\(pads[index].name)  vel:\(Int(velocity * 127))"
            flash(index: index, velocity: velocity)
        } else {
            lastHit = "\(address)  vel:\(Int(velocity * 127))"
        }

        // Hit count + avatar rotation (every 7 hits)
        hitCount += 1
        if hitCount % hitsPerAvatar == 0 {
            avatarIndex = (avatarIndex + 1) % avatarCount
        }

        // Avatar animation triggers
        if address == "/drum/kick" {
            kickTrigger += 1
        } else if address.hasPrefix("/drum/snare") {
            snareTrigger += 1
        } else if address.hasPrefix("/drum/hihat") {
            hihatTrigger += 1
        } else if address.hasPrefix("/drum/ride") {
            rideTrigger += 1
        }
    }

    private func flash(index: Int, velocity: Float) {
        pads[index].isFlashing = true
        pads[index].lastVelocity = max(0.01, velocity)

        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(200))
            guard let self else { return }
            self.pads[index].isFlashing = false
        }
    }

    // MARK: - Default Layout (used by SettingsPanel)

    static let defaultPads: [DrumPad] = [
        DrumPad(id: 0, oscAddress: "/drum/kick",         name: "Kick",    midiNote: 36,
                position: SIMD3( 0.00, -0.28,  0.06), baseColor: .red),
        DrumPad(id: 1, oscAddress: "/drum/snare",        name: "Snare",   midiNote: 38,
                position: SIMD3(-0.20,  0.00,  0.00), baseColor: .orange),
        DrumPad(id: 2, oscAddress: "/drum/hihat/closed", name: "HH Cls",  midiNote: 42,
                position: SIMD3(-0.40,  0.18, -0.04), baseColor: .yellow),
        DrumPad(id: 3, oscAddress: "/drum/hihat/open",   name: "HH Opn",  midiNote: 46,
                position: SIMD3(-0.45,  0.26,  0.04), baseColor: .green),
        DrumPad(id: 4, oscAddress: "/drum/tom/high",     name: "Tom Hi",  midiNote: 48,
                position: SIMD3(-0.10,  0.27, -0.04), baseColor: .cyan),
        DrumPad(id: 5, oscAddress: "/drum/tom/mid",      name: "Tom Mid", midiNote: 45,
                position: SIMD3( 0.10,  0.24, -0.04), baseColor: .blue),
        DrumPad(id: 6, oscAddress: "/drum/tom/low",      name: "Tom Lo",  midiNote: 43,
                position: SIMD3( 0.30,  0.19, -0.04), baseColor: .indigo),
        DrumPad(id: 7, oscAddress: "/drum/crash",        name: "Crash",   midiNote: 49,
                position: SIMD3(-0.52,  0.38, -0.04), baseColor: .purple),
        DrumPad(id: 8, oscAddress: "/drum/ride",         name: "Ride",    midiNote: 51,
                position: SIMD3( 0.52,  0.35, -0.04), baseColor: .pink),
    ]
}
