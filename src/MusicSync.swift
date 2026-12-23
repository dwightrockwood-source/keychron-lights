import Foundation
import CoreAudio
import AudioToolbox

/// Listens to whatever the Mac is playing using a Core Audio "process tap".
/// The tap only COPIES the sound; it doesn't pause, mute, or change your music,
/// and it never touches your microphone. macOS asks once for
/// "System Audio Recording" permission.
final class MusicTap {
    struct Levels { var level: Float = 0; var bass: Float = 0 }

    private var tapID = AudioObjectID(kAudioObjectUnknown)
    private var aggID = AudioObjectID(kAudioObjectUnknown)
    private var procID: AudioDeviceIOProcID?
    private let queue = DispatchQueue(label: "keychron.musictap", qos: .userInitiated)
    private let lock = NSLock()
    private var acc = Levels()
    private var accCount: Int = 0
    private var lowpass: Float = 0
    private(set) var running = false
    private(set) var callbacks = 0

    enum TapError: LocalizedError {
        case failed(String, OSStatus)
        var errorDescription: String? {
            if case .failed(let what, let s) = self { return "\(what) failed (\(s))" }
            return nil
        }
    }

    func start() throws {
        guard !running else { return }
        let desc = CATapDescription(stereoGlobalTapButExcludeProcesses: [])
        desc.uuid = UUID()
        desc.name = "Keychron Lights Music Sync"
        desc.isPrivate = true
        desc.muteBehavior = .unmuted          // keep playing normally
        var tap = AudioObjectID(kAudioObjectUnknown)
        var err = AudioHardwareCreateProcessTap(desc, &tap)
        guard err == noErr else { throw TapError.failed("Audio tap", err) }
        tapID = tap

        // An aggregate device that contains ONLY the tap (no speakers, no mic), so
        // AirPods never get switched into "headset/call" mode.
        let agg: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Keychron Lights Tap",
            kAudioAggregateDeviceUIDKey: "com.codie.keychronlights.tap.\(UUID().uuidString)",
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceSubDeviceListKey: [] as [Any],
            kAudioAggregateDeviceTapListKey: [[
                kAudioSubTapDriftCompensationKey: true,
                kAudioSubTapUIDKey: desc.uuid.uuidString,
            ]],
        ]
        var a = AudioObjectID(kAudioObjectUnknown)
        err = AudioHardwareCreateAggregateDevice(agg as CFDictionary, &a)
        guard err == noErr else { cleanup(); throw TapError.failed("Aggregate device", err) }
        aggID = a

        err = AudioDeviceCreateIOProcIDWithBlock(&procID, aggID, queue) { [weak self] _, inData, _, _, _ in
            self?.process(inData)
        }
        guard err == noErr else { cleanup(); throw TapError.failed("Audio callback", err) }
        err = AudioDeviceStart(aggID, procID)
        guard err == noErr else { cleanup(); throw TapError.failed("Audio start", err) }
        running = true
    }

    func stop() {
        guard running else { return }
        cleanup()
        running = false
    }

    private func cleanup() {
        if aggID != kAudioObjectUnknown, let p = procID {
            AudioDeviceStop(aggID, p)
            AudioDeviceDestroyIOProcID(aggID, p)
        }
        procID = nil
        if aggID != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(aggID); aggID = kAudioObjectUnknown }
        if tapID != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tapID); tapID = kAudioObjectUnknown }
    }

    private func process(_ inData: UnsafePointer<AudioBufferList>) {
        let abl = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inData))
        var sumSq: Float = 0, bassSq: Float = 0, n = 0
        var lp = lowpass
        let k: Float = 0.02   // ~150 Hz one-pole low-pass at 48 kHz
        for buf in abl {
            guard let p = buf.mData?.assumingMemoryBound(to: Float.self) else { continue }
            let count = Int(buf.mDataByteSize) / MemoryLayout<Float>.size
            let ch = max(1, Int(buf.mNumberChannels))
            var i = 0
            while i < count {
                var s: Float = 0
                for c in 0..<ch where i + c < count { s += p[i + c] }
                s /= Float(ch)
                sumSq += s * s
                lp += k * (s - lp)
                bassSq += lp * lp
                n += 1
                i += ch
            }
        }
        lowpass = lp
        callbacks += 1
        guard n > 0 else { return }
        lock.lock()
        acc.level += sqrtf(sumSq / Float(n))
        acc.bass += sqrtf(bassSq / Float(n))
        accCount += 1
        lock.unlock()
    }

    /// Average loudness since the last call (0 = silence).
    func takeLevels() -> Levels {
        lock.lock(); defer { lock.unlock() }
        guard accCount > 0 else { return Levels() }
        let l = Levels(level: acc.level / Float(accCount), bass: acc.bass / Float(accCount))
        acc = Levels(); accCount = 0
        return l
    }
}

enum MusicStyle: String, Codable, CaseIterable, Identifiable {
    case pulse, rainbow, beatJump
    var id: String { rawValue }
    var name: String {
        switch self {
        case .pulse: return "Pulse"
        case .rainbow: return "Rainbow Flow"
        case .beatJump: return "Beat Jump"
        }
    }
    var blurb: String {
        switch self {
        case .pulse: return "Your color glows with the beat"
        case .rainbow: return "Colors drift and kick on the bass"
        case .beatJump: return "New color on every beat"
        }
    }
    var symbol: String {
        switch self {
        case .pulse: return "waveform.path.ecg"
        case .rainbow: return "rainbow"
        case .beatJump: return "sparkles"
        }
    }
}

/// Turns loudness into lighting, 10 times a second (gentle on the keyboard link and battery).
final class MusicEngine {
    private var peak: Float = 0.006
    private var bassAvg: Float = 0.001
    private var smooth: Float = 0
    private var flash: Float = 0
    private var hue: Double = 0
    private var lastBeat = Date.distantPast
    private(set) var meter: Float = 0

    func step(_ lv: MusicTap.Levels, base: Lighting, style: MusicStyle) -> Lighting {
        // auto volume: follow the loudest recent sound, slowly forget it
        peak = max(lv.level, peak * 0.985, 0.006)
        let norm = min(1, lv.level / peak)
        smooth = smooth * 0.4 + norm * 0.6
        // beat = bass jumps well above its recent average
        var beat = false
        if lv.bass > bassAvg * 1.45 && lv.bass > 0.0015 && Date().timeIntervalSince(lastBeat) > 0.28 {
            beat = true; lastBeat = Date()
        }
        bassAvg = bassAvg * 0.9 + lv.bass * 0.1
        flash = beat ? 1 : flash * 0.6
        meter = lv.level < 0.0005 ? 0 : max(smooth, flash)

        var out = base
        out.effect = 1                     // solid color: we drive it ourselves
        let maxB = Float(max(base.brightness, 40))
        let minB = maxB * 0.12
        let silent = lv.level < 0.0005
        let drive: Float
        switch style {
        case .pulse:
            drive = silent ? 0.25 : max(powf(smooth, 1.3), flash)
        case .rainbow:
            hue += silent ? 0.002 : 0.008 + Double(smooth) * 0.02
            if beat { hue += 0.08 }
            out.hue = Int((hue.truncatingRemainder(dividingBy: 1)) * 255)
            out.sat = 255
            drive = silent ? 0.25 : max(powf(smooth, 1.2), flash)
        case .beatJump:
            if beat { hue = Double.random(in: 0..<1) }
            if hue == 0 { hue = Double(base.hue) / 255 }
            out.hue = Int(hue * 255)
            out.sat = 255
            drive = silent ? 0.25 : max(flash, powf(smooth, 1.6) * 0.6)
        }
        // round to steps so tiny wiggles don't cause extra messages
        let b = minB + (maxB - minB) * min(1, drive)
        out.brightness = min(255, Int((b / 8).rounded()) * 8)
        out.hue = (out.hue / 2) * 2
        return out
    }
}
