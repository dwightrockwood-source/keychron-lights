import Foundation
import IOKit
import IOKit.hid

/// What the keyboard's lights are set to (VIA "custom value" channel 3 = rgb_matrix).
/// All numbers are 0...255, exactly like the keyboard stores them.
struct Lighting: Codable, Equatable {
    var effect: Int = 1        // 0 = off, 1 = solid color, ... (see Effects)
    var brightness: Int = 255
    var speed: Int = 128
    var hue: Int = 170         // QMK hue: 0...255 goes once around the color wheel
    var sat: Int = 255
}

enum ConnectionStatus: Equatable {
    case searching
    case notFound
    case dongleOnly            // Keychron Link is plugged in but the keyboard won't answer through it
    case bluetoothOnly         // keyboard is on Bluetooth, which has no settings channel
    case connected(name: String, wireless: Bool)
    case needsPermission
    case error(String)

    var label: String {
        switch self {
        case .searching: return "Looking for keyboard…"
        case .notFound: return "Keyboard not found"
        case .dongleOnly: return "Needs the cable for lights"
        case .bluetoothOnly: return "On Bluetooth: needs the cable"
        case .connected(_, let w): return w ? "Connected (wireless)" : "Connected (cable)"
        case .needsPermission: return "Permission needed"
        case .error(let e): return e
        }
    }
    var isConnected: Bool { if case .connected = self { return true } else { return false } }
}

/// Talks to Keychron keyboards using the standard QMK/VIA raw-HID protocol
/// (usage page 0xFF60, usage 0x61, 32-byte reports).
///
/// SAFETY: this class can only build the commands listed in `Cmd` below:
/// get protocol version, get/set an rgb_matrix value, and save rgb_matrix values.
/// It never sends firmware, bootloader, EEPROM-reset or keymap commands.
final class KeychronHID {
    static let vid = 0x3434
    static let linkPID = 0xD030           // Keychron Link 2.4 GHz receiver
    static let usagePage = 0xFF60, usage = 0x61
    static let reportLen = 32

    enum Cmd: UInt8 {
        case getProtocolVersion = 0x01
        case customSetValue = 0x07
        case customGetValue = 0x08
        case customSave = 0x09
    }
    static let rgbChannel: UInt8 = 3       // id_qmk_rgb_matrix_channel
    enum Value: UInt8 { case brightness = 1, effect = 2, speed = 3, color = 4 }

    final class Dev {
        let ref: IOHIDDevice
        let name: String
        let pid: Int
        var buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 64)
        var wireless: Bool { pid == KeychronHID.linkPID || name.lowercased().contains("link") }
        init(ref: IOHIDDevice) {
            self.ref = ref
            name = ((IOHIDDeviceGetProperty(ref, kIOHIDProductKey as CFString) as? String) ?? "Keychron")
                .trimmingCharacters(in: .whitespaces)
            pid = (IOHIDDeviceGetProperty(ref, kIOHIDProductIDKey as CFString) as? Int) ?? 0
        }
    }

    var onStatus: ((ConnectionStatus) -> Void)?
    /// Called (on main) right after a keyboard starts answering, with what its lights are set to now.
    var onConnected: ((Lighting?) -> Void)?
    var log: ((String) -> Void)?

    private var manager: IOHIDManager?
    private var devices: [Dev] = []
    private(set) var active: Dev?
    private let queue = DispatchQueue(label: "keychron.hid", qos: .userInitiated)
    private let lock = NSLock()

    // one request in flight at a time
    private var waitingFor: [UInt8]?
    private var reply: [UInt8]?
    private let replySem = DispatchSemaphore(value: 0)

    // coalesced lighting writes
    private var desired: Lighting?
    private var lastSent: Lighting?
    private var saveRequested = false
    private var busy = false
    private var failures = 0
    private var probeTimer: Timer?

    func start() {
        let m = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        manager = m
        // Only the raw-HID config collection: never the typing interface.
        let match: [String: Any] = [
            kIOHIDVendorIDKey as String: Self.vid,
            kIOHIDDeviceUsagePageKey as String: Self.usagePage,
            kIOHIDDeviceUsageKey as String: Self.usage,
        ]
        IOHIDManagerSetDeviceMatching(m, match as CFDictionary)
        let ctx = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(m, { ctx, _, _, dev in
            guard let ctx else { return }
            Unmanaged<KeychronHID>.fromOpaque(ctx).takeUnretainedValue().attached(dev)
        }, ctx)
        IOHIDManagerRegisterDeviceRemovalCallback(m, { ctx, _, _, dev in
            guard let ctx else { return }
            Unmanaged<KeychronHID>.fromOpaque(ctx).takeUnretainedValue().removed(dev)
        }, ctx)
        IOHIDManagerScheduleWithRunLoop(m, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        let r = IOHIDManagerOpen(m, IOOptionBits(kIOHIDOptionsTypeNone))
        if r == kIOReturnNotPermitted { onStatus?(.needsPermission) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self, self.active == nil else { return }
            if self.devices.isEmpty { self.onStatus?(self.idleStatus()) }
        }
        // Keep checking now and then (keyboard may wake up, or get plugged in by cable).
        probeTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in
            guard let self, self.active == nil else { return }
            if self.devices.isEmpty { self.onStatus?(self.idleStatus()) } else { self.probeAll() }
        }
    }

    private func attached(_ ref: IOHIDDevice) {
        let r = IOHIDDeviceOpen(ref, IOOptionBits(kIOHIDOptionsTypeNone))
        if r == kIOReturnNotPermitted { onStatus?(.needsPermission); return }
        guard r == kIOReturnSuccess else { log?(String(format: "open failed 0x%08x", r)); return }
        let d = Dev(ref: ref)
        devices.append(d)
        let ctx = Unmanaged.passUnretained(self).toOpaque()
        IOHIDDeviceRegisterInputReportCallback(ref, d.buffer, 64, { ctx, _, _, _, _, report, len in
            guard let ctx else { return }
            let bytes = Array(UnsafeBufferPointer(start: report, count: len))
            Unmanaged<KeychronHID>.fromOpaque(ctx).takeUnretainedValue().received(bytes)
        }, ctx)
        log?("found \(d.name) pid=\(String(format: "0x%04X", d.pid))")
        probeAll()
    }

    private func removed(_ ref: IOHIDDevice) {
        devices.removeAll { CFEqual($0.ref, ref) }
        if let a = active, CFEqual(a.ref, ref) {
            active = nil
            lock.lock(); lastSent = nil; lock.unlock()
            onStatus?(devices.isEmpty ? idleStatus() : .searching)
            probeAll()
        }
    }

    /// Ask every candidate "what VIA version are you?" and use the best one that answers.
    /// A wired keyboard is preferred over the wireless receiver.
    private func probeAll() {
        let cands = devices.sorted { !$0.wireless && $1.wireless }
        queue.async {
            for d in cands {
                if let a = self.active, !a.wireless || d.wireless { break }  // already have something as good
                if let rep = self.transact(d, [Cmd.getProtocolVersion.rawValue], timeout: 0.8), rep.count >= 3 {
                    let ver = Int(rep[1]) << 8 | Int(rep[2])
                    let lighting = self.readLighting(d)
                    DispatchQueue.main.async {
                        self.log?("\(d.name) answered, VIA protocol \(ver)")
                        self.active = d
                        self.failures = 0
                        self.lock.lock(); self.lastSent = lighting; self.lock.unlock()
                        self.onStatus?(.connected(name: d.name, wireless: d.wireless))
                        self.onConnected?(lighting)
                    }
                    return
                }
            }
            DispatchQueue.main.async {
                guard self.active == nil else { return }
                self.onStatus?(self.idleStatus())
            }
        }
    }

    private func received(_ bytes: [UInt8]) {
        lock.lock()
        defer { lock.unlock() }
        guard let w = waitingFor, !bytes.isEmpty else { return }
        let match: Bool
        if bytes[0] == 0xFF { match = true }              // "unhandled command"
        else if w[0] == Cmd.customGetValue.rawValue || w[0] == Cmd.customSetValue.rawValue {
            match = bytes.count >= 3 && bytes[0] == w[0] && bytes[1] == w[1] && bytes[2] == w[2]
        } else { match = bytes[0] == w[0] }
        if match {
            reply = bytes
            waitingFor = nil
            replySem.signal()
        }
    }

    /// Send one 32-byte report and wait for the matching answer. Runs on `queue` only.
    private func transact(_ d: Dev, _ bytes: [UInt8], timeout: Double = 0.5) -> [UInt8]? {
        precondition(Cmd(rawValue: bytes[0]) != nil, "only whitelisted VIA lighting commands may be sent")
        var out = [UInt8](repeating: 0, count: Self.reportLen)
        for (i, b) in bytes.prefix(Self.reportLen).enumerated() { out[i] = b }
        while replySem.wait(timeout: .now()) == .success {}   // clear stale signals
        lock.lock(); waitingFor = out; reply = nil; lock.unlock()
        let r = out.withUnsafeBufferPointer {
            IOHIDDeviceSetReport(d.ref, kIOHIDReportTypeOutput, 0, $0.baseAddress!, $0.count)
        }
        if r != kIOReturnSuccess {
            lock.lock(); waitingFor = nil; lock.unlock()
            if r == kIOReturnNotPermitted { DispatchQueue.main.async { self.onStatus?(.needsPermission) } }
            return nil
        }
        guard replySem.wait(timeout: .now() + timeout) == .success else {
            lock.lock(); waitingFor = nil; lock.unlock()
            return nil
        }
        lock.lock(); let rep = reply; lock.unlock()
        if let rep, rep.first == 0xFF { return nil }
        return rep
    }

    private func getValue(_ d: Dev, _ v: Value) -> [UInt8]? {
        guard let r = transact(d, [Cmd.customGetValue.rawValue, Self.rgbChannel, v.rawValue]), r.count >= 5 else { return nil }
        return Array(r[3...4])
    }

    private func readLighting(_ d: Dev) -> Lighting? {
        guard let b = getValue(d, .brightness), let e = getValue(d, .effect),
              let s = getValue(d, .speed), let c = getValue(d, .color) else { return nil }
        return Lighting(effect: Int(e[0]), brightness: Int(b[0]), speed: Int(s[0]), hue: Int(c[0]), sat: Int(c[1]))
    }

    // MARK: public API

    /// Read what the keyboard is showing right now.
    func read(_ done: @escaping (Lighting?) -> Void) {
        queue.async {
            let l = self.active.flatMap { self.readLighting($0) }
            DispatchQueue.main.async { done(l) }
        }
    }

    /// Make the keyboard look like `l`. Rapid calls are merged so only the newest gets sent,
    /// and only the values that actually changed are sent.
    func set(_ l: Lighting) {
        lock.lock()
        desired = l
        let start = !busy
        if start { busy = true }
        lock.unlock()
        if start { queue.async { self.drain() } }
    }

    /// Store the current lights in the keyboard's memory so they survive turning it off.
    func save() {
        lock.lock()
        saveRequested = true
        let start = !busy
        if start { busy = true }
        lock.unlock()
        if start { queue.async { self.drain() } }
    }

    private func drain() {
        while true {
            lock.lock()
            let want = desired, doSave = saveRequested, prev = lastSent
            desired = nil; saveRequested = false
            if want == nil && !doSave { busy = false; lock.unlock(); return }
            lock.unlock()
            guard let d = active else { lock.lock(); busy = false; lock.unlock(); return }
            var ok = true
            if let w = want {
                var sent = prev ?? Lighting(effect: -1, brightness: -1, speed: -1, hue: -1, sat: -1)
                let c = Self.rgbChannel, set = Cmd.customSetValue.rawValue
                if w.effect != sent.effect {
                    ok = ok && transact(d, [set, c, Value.effect.rawValue, UInt8(clamping: w.effect)]) != nil
                    if ok { sent.effect = w.effect }
                }
                if ok && (w.hue != sent.hue || w.sat != sent.sat) {
                    ok = transact(d, [set, c, Value.color.rawValue, UInt8(clamping: w.hue), UInt8(clamping: w.sat)]) != nil
                    if ok { sent.hue = w.hue; sent.sat = w.sat }
                }
                if ok && w.brightness != sent.brightness {
                    ok = transact(d, [set, c, Value.brightness.rawValue, UInt8(clamping: w.brightness)]) != nil
                    if ok { sent.brightness = w.brightness }
                }
                if ok && w.speed != sent.speed {
                    ok = transact(d, [set, c, Value.speed.rawValue, UInt8(clamping: w.speed)]) != nil
                    if ok { sent.speed = w.speed }
                }
                lock.lock(); lastSent = sent; lock.unlock()
            }
            if ok && doSave {
                ok = transact(d, [Cmd.customSave.rawValue, Self.rgbChannel], timeout: 1.0) != nil
            }
            if ok { failures = 0 } else {
                failures += 1
                if failures >= 3 {
                    // keyboard stopped answering (asleep / unplugged) → look again
                    failures = 0
                    DispatchQueue.main.async {
                        self.active = nil
                        self.lock.lock(); self.lastSent = nil; self.lock.unlock()
                        self.onStatus?(.searching)
                        self.probeAll()
                    }
                    lock.lock(); busy = false; desired = want ?? desired; lock.unlock()
                    return
                }
            }
        }
    }

    /// Status to show when no keyboard answers.
    private func idleStatus() -> ConnectionStatus {
        if !devices.isEmpty && devices.allSatisfy({ $0.wireless }) { return .dongleOnly }
        if Self.keychronTransports().contains(where: { $0.lowercased().contains("bluetooth") }) { return .bluetoothOnly }
        return .notFound
    }

    /// Reads the I/O Registry only (no device access, no permission needed).
    static func keychronTransports() -> [String] {
        var it: io_iterator_t = 0
        let m = IOServiceMatching("IOHIDDevice") as NSMutableDictionary
        m["VendorID"] = vid
        guard IOServiceGetMatchingServices(kIOMainPortDefault, m, &it) == KERN_SUCCESS else { return [] }
        var out: [String] = []
        while true {
            let svc = IOIteratorNext(it)
            if svc == 0 { break }
            if let t = IORegistryEntryCreateCFProperty(svc, "Transport" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? String {
                out.append(t)
            }
            IOObjectRelease(svc)
        }
        IOObjectRelease(it)
        return out
    }

    static func requestPermission() { _ = IOHIDRequestAccess(kIOHIDRequestTypeListenEvent) }
}
