import Foundation
import AppKit

/// `Keychron Lights --selftest`: read the lights, change the color, read back,
/// then put everything back exactly how it was. Nothing is saved to the keyboard.
enum SelfTest {
    static func run() {
        let hid = KeychronHID()
        var original: Lighting?
        var step = 0
        func out(_ s: String) { print(s); fflush(stdout) }
        hid.log = { out("log: \($0)") }
        hid.onStatus = { s in
            out("status: \(s.label)")
            if s == .dongleOnly || s == .notFound || s == .bluetoothOnly { if step == 0 { step = -1; out("RESULT: no keyboard answered"); exit(2) } }
        }
        hid.onConnected = { l in
            guard step == 0 else { return }
            step = 1
            guard let l else { out("RESULT: connected but could not read"); exit(3) }
            original = l
            out("read: \(l)")
            var test = l
            test.hue = (l.hue + 85) % 256; test.sat = 255
            if test.effect == 0 { test.effect = 1 }
            hid.set(test)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                hid.read { back in
                    out("after test change: \(String(describing: back))")
                    let ok1 = back?.hue == test.hue && back?.sat == test.sat && back?.effect == test.effect
                    hid.set(original!)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        hid.read { restored in
                            out("after restore: \(String(describing: restored))")
                            let ok2 = restored == original
                            out("RESULT: change \(ok1 ? "OK" : "FAILED"), restore \(ok2 ? "OK" : "FAILED")")
                            exit(ok1 && ok2 ? 0 : 1)
                        }
                    }
                }
            }
        }
        hid.start()
        DispatchQueue.main.asyncAfter(deadline: .now() + 20) { out("RESULT: timeout"); exit(4) }
        RunLoop.main.run()
    }

    /// `--tapprobe`: start the music tap for 4 seconds and print loudness, to check it works.
    static func tapProbe() {
        let tap = MusicTap()
        do { try tap.start() } catch { print("tap error: \(error.localizedDescription)"); exit(1) }
        if CommandLine.arguments.contains("--beep") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                for (i, n) in ["Submarine", "Glass", "Hero"].enumerated() {
                    DispatchQueue.main.asyncAfter(deadline: .now() + Double(i)) {
                        let s = NSSound(named: n); s?.volume = 0.15; s?.play()
                    }
                }
            }
        }
        for _ in 0..<10 {
            RunLoop.main.run(until: Date().addingTimeInterval(0.5))
            let l = tap.takeLevels()
            print(String(format: "level %.4f  bass %.4f  callbacks %d", l.level, l.bass, tap.callbacks)); fflush(stdout)
        }
        tap.stop()
        print("tap ok")
        exit(0)
    }
}
