import Foundation
import Combine
import Network

public enum OSCArgument: Sendable {
    case int(Int32)
    case float(Float)
    case string(String)

    var floatValue: Float? {
        switch self {
        case .float(let v): return v
        case .int(let v):   return Float(v)
        case .string:       return nil
        }
    }
}

@MainActor
final class OSCReceiver: ObservableObject {
    @Published private(set) var isListening = false
    @Published private(set) var lastError: String?

    private var listener: NWListener?
    private var onMessage: ((String, [OSCArgument]) -> Void)?

    func start(port: UInt16, onMessage: @escaping (String, [OSCArgument]) -> Void) {
        stop()
        self.onMessage = onMessage

        guard let nwPort = NWEndpoint.Port(rawValue: port) else {
            lastError = "Invalid port: \(port)"
            return
        }

        do {
            listener = try NWListener(using: .udp, on: nwPort)
        } catch {
            lastError = error.localizedDescription
            return
        }

        listener?.stateUpdateHandler = { [weak self] state in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    switch state {
                    case .ready:
                        self?.isListening = true
                        self?.lastError = nil
                    case .failed(let error):
                        self?.isListening = false
                        self?.lastError = error.localizedDescription
                    case .cancelled:
                        self?.isListening = false
                    default:
                        break
                    }
                }
            }
        }

        listener?.newConnectionHandler = { [weak self] connection in
            connection.start(queue: .main)
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    self?.receiveLoop(connection)
                }
            }
        }

        listener?.start(queue: .main)
    }

    func stop() {
        listener?.cancel()
        listener = nil
        isListening = false
    }

    private func receiveLoop(_ connection: NWConnection) {
        connection.receiveMessage { [weak self] data, _, _, error in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    if let data, !data.isEmpty,
                       let (address, args) = OSCReceiver.parseOSC(data: data) {
                        self?.onMessage?(address, args)
                    }
                    if error == nil {
                        self?.receiveLoop(connection)
                    }
                }
            }
        }
    }

    // MARK: - OSC Parsing

    private static func parseOSC(data: Data) -> (String, [OSCArgument])? {
        let bytes = [UInt8](data)

        guard let addrNul = bytes.firstIndex(of: 0) else { return nil }
        let address = String(bytes: bytes[0..<addrNul], encoding: .utf8) ?? ""
        guard address.hasPrefix("/") else { return nil }

        var offset = (addrNul + 4) & ~3
        guard offset < bytes.count else { return (address, []) }

        guard bytes[offset] == UInt8(ascii: ",") else { return (address, []) }
        let tagStart = offset + 1
        guard let tagNul = bytes[tagStart...].firstIndex(of: 0) else { return (address, []) }
        let tags = String(bytes: bytes[tagStart..<tagNul], encoding: .utf8) ?? ""
        offset = (tagNul + 4) & ~3

        var args: [OSCArgument] = []
        for tag in tags {
            switch tag {
            case "i":
                guard offset + 4 <= bytes.count else { return (address, args) }
                let v = UInt32(bytes[offset]) << 24 | UInt32(bytes[offset+1]) << 16
                      | UInt32(bytes[offset+2]) << 8  | UInt32(bytes[offset+3])
                args.append(.int(Int32(bitPattern: v)))
                offset += 4

            case "f":
                guard offset + 4 <= bytes.count else { return (address, args) }
                let v = UInt32(bytes[offset]) << 24 | UInt32(bytes[offset+1]) << 16
                      | UInt32(bytes[offset+2]) << 8  | UInt32(bytes[offset+3])
                args.append(.float(Float(bitPattern: v)))
                offset += 4

            case "s":
                let strStart = offset
                while offset < bytes.count, bytes[offset] != 0 { offset += 1 }
                let s = String(bytes: bytes[strStart..<offset], encoding: .utf8) ?? ""
                args.append(.string(s))
                offset = (offset + 4) & ~3

            default:
                break
            }
        }

        return (address, args)
    }
}
