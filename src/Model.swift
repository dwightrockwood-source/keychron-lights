import Foundation
import SwiftUI
import AppKit

struct Favorite: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var lighting: Lighting
}

final class AppModel: ObservableObject {
    @Published var lighting: Lighting { didSet { if lighting != oldValue { changed() } } }
    @Published var favorites: [Favorite] = [] { didSet { saveFavorites() } }
    @Published var status: ConnectionStatus = .searching
    @Published var musicOn = false { didSet { if musicOn != oldValue { musicOn ? startMusic() : stopMusic() } } }
    @Published var musicStyle: MusicStyle = .pulse { didSet { savePrefs() } }
    @Published var musicMessage: String?
    @Published var meter: Float = 0
    @Published var liveMusicLook: Lighting?

    let hid = KeychronHID()
    private let tap = MusicTap()
    private let engine = MusicEngine()
    private var musicTimer: Timer?
    private var saveWork: DispatchWorkItem?
    private var quietUpdate = false
    private let dir: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        dir = base.appendingPathComponent("Keychron Lights", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        lighting = (try? JSONDecoder().decode(Lighting.self, from: Data(contentsOf: dir.appendingPathComponent("state.json")))) ?? Lighting()
        if let f = try? JSONDecoder().decode([Favorite].self, from: Data(contentsOf: dir.appendingPathComponent("favorites.json"))) {
            favorites = f
        } else {
            favorites = [
                Favorite(name: "Ocean", lighting: Lighting(effect: 1, brightness: 255, speed: 128, hue: 150, sat: 255)),
                Favorite(name: "Rainbow", lighting: Lighting(effect: 5, brightness: 255, speed: 110, hue: 0, sat: 255)),
                Favorite(name: "Sunset", lighting: Lighting(effect: 2, brightness: 230, speed: 90, hue: 12, sat: 240)),
            ]
        }
        if let s = UserDefaults.standard.string(forKey: "musicStyle"), let m = MusicStyle(rawValue: s) { musicStyle = m }

        hid.onStatus = { [weak self] s in self?.status = s }
        hid.onConnected = { [weak self] l in
            guard let self else { return }
            if self.musicOn { return }
            // the keyboard is the boss: show what it's actually set to
            if let l { self.quietUpdate = true; self.lighting = l; self.quietUpdate = false }
        }
        hid.start()
    }

    // MARK: helpers
    var effect: EffectInfo { Effects.info(lighting.effect) }
    var isOff: Bool { lighting.effect == 0 }
    var lastEffect: Int {
        get { UserDefaults.standard.integer(forKey: "lastEffect").clamped(1, 24) }
        set { UserDefaults.standard.set(newValue, forKey: "lastEffect") }
    }
    /// What's on the keyboard right now (music look while syncing).
    var shown: Lighting { musicOn ? (liveMusicLook ?? lighting) : lighting }
    var currentColor: Color { Self.color(lighting) }
    var hex: String {
        let c = NSColor(hue: CGFloat(lighting.hue) / 255, saturation: CGFloat(lighting.sat) / 255, brightness: 1, alpha: 1)
        return String(format: "%02X%02X%02X", Int(c.redComponent * 255), Int(c.greenComponent * 255), Int(c.blueComponent * 255))
    }
    static func color(_ l: Lighting) -> Color {
        Color(hue: Double(l.hue) / 255, saturation: Double(l.sat) / 255, brightness: 1)
    }

    // MARK: actions
    func select(effect id: Int) {
        lighting.effect = id
        if id != 0 { lastEffect = id }
    }
    func togglePower() {
        if isOff { select(effect: lastEffect == 0 ? 1 : lastEffect) } else { lastEffect = lighting.effect; lighting.effect = 0 }
    }
    func setHS(_ h: Double, _ s: Double) {   // 0...1
        var l = lighting
        l.hue = Int((h * 255).rounded()).clamped(0, 255)
        l.sat = Int((s * 255).rounded()).clamped(0, 255)
        lighting = l
    }
    func setRGB(_ r: Int, _ g: Int, _ b: Int) {
        let c = NSColor(srgbRed: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: 1)
        setHS(Double(c.hueComponent), Double(c.saturationComponent))
    }
    func setHex(_ s: String) -> Bool {
        let t = s.trimmingCharacters(in: CharacterSet(charactersIn: "# ")).uppercased()
        guard t.count == 6, let v = Int(t, radix: 16) else { return false }
        setRGB(v >> 16 & 255, v >> 8 & 255, v & 255); return true
    }

    func saveFavorite(named name: String) {
        let n = name.trimmingCharacters(in: .whitespaces)
        favorites.append(Favorite(name: n.isEmpty ? "Favorite \(favorites.count + 1)" : n, lighting: lighting))
    }
    func applyFavorite(_ f: Favorite) { musicOn = false; lighting = f.lighting }
    func rename(_ f: Favorite, to name: String) { if let i = favorites.firstIndex(of: f) { favorites[i].name = name } }
    func delete(_ f: Favorite) { favorites.removeAll { $0.id == f.id } }

    func reconnect() { hid.read { [weak self] l in if let l, let self, !self.musicOn { self.quietUpdate = true; self.lighting = l; self.quietUpdate = false } } }

    private func changed() {
        saveState()
        if quietUpdate || musicOn { return }
        hid.set(lighting)
        // remember it on the keyboard a few seconds after you stop fiddling
        saveWork?.cancel()
        let w = DispatchWorkItem { [weak self] in guard let self, !self.musicOn else { return }; self.hid.save() }
        saveWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: w)
    }

    // MARK: music sync
    private func startMusic() {
        saveWork?.cancel()
        do {
            try tap.start()
            musicMessage = nil
        } catch {
            musicMessage = "Couldn't listen to Mac audio: \(error.localizedDescription). Allow Keychron Lights in System Settings → Privacy & Security → Screen & System Audio Recording."
            musicOn = false
            return
        }
        var silentTicks = 0
        musicTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self else { return }
            let lv = self.tap.takeLevels()
            let look = self.engine.step(lv, base: self.lighting.effect == 0 ? Lighting() : self.lighting, style: self.musicStyle)
            self.meter = self.engine.meter
            self.liveMusicLook = look
            self.hid.set(look)
            silentTicks = lv.level < 0.0005 ? silentTicks + 1 : 0
            if silentTicks == 100 {
                self.musicMessage = "Not hearing anything. Play some music! If music IS playing, allow Keychron Lights under Privacy & Security → Screen & System Audio Recording (System Audio Recording Only)."
            } else if silentTicks == 0 && self.musicMessage != nil {
                self.musicMessage = nil
            }
        }
    }
    private func stopMusic() {
        musicTimer?.invalidate(); musicTimer = nil
        tap.stop()
        meter = 0
        liveMusicLook = nil
        hid.set(lighting)       // back to your normal look
    }

    // MARK: storage
    private func saveState() { if let d = try? JSONEncoder().encode(lighting) { try? d.write(to: dir.appendingPathComponent("state.json")) } }
    private func saveFavorites() { if let d = try? JSONEncoder().encode(favorites) { try? d.write(to: dir.appendingPathComponent("favorites.json")) } }
    private func savePrefs() { UserDefaults.standard.set(musicStyle.rawValue, forKey: "musicStyle") }

    func openPrivacySettings() {
        KeychronHID.requestPermission()
        if let u = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") { NSWorkspace.shared.open(u) }
    }
    func openAudioPrivacy() {
        if let u = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AudioCapture") { NSWorkspace.shared.open(u) }
    }
}

extension Int { func clamped(_ a: Int, _ b: Int) -> Int { Swift.max(a, Swift.min(b, self)) } }
