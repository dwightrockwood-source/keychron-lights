import SwiftUI
import AppKit

// MARK: - Helpers

struct VisualEffect: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView(); v.material = material; v.blendingMode = .behindWindow; v.state = .active; return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) { v.material = material }
}

let rainbow: [Color] = [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .pink, .red]

func previewColors(_ l: Lighting) -> [Color] {
    let e = Effects.info(l.effect)
    if l.effect == 0 { return [Color(white: 0.12), Color(white: 0.06)] }
    if !e.usesColor { return rainbow }
    let c = AppModel.color(l)
    return [c, c.opacity(0.35), c]
}

// MARK: - Root

struct ContentView: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        HStack(spacing: 0) {
            Sidebar().frame(width: 260).background(VisualEffect(material: .sidebar))
            Divider().opacity(0.3)
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HeroCard()
                    MusicPanel()
                    HStack(alignment: .top, spacing: 22) {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionTitle("Effects", symbol: "sparkles.rectangle.stack")
                            EffectGrid()
                        }
                        .frame(maxWidth: .infinity)
                        VStack(alignment: .leading, spacing: 22) {
                            ColorPanel()
                            TuningPanel()
                        }
                        .frame(width: 320)
                    }
                    .disabled(model.musicOn)
                    .opacity(model.musicOn ? 0.45 : 1)
                    .overlay(alignment: .top) {
                        if model.musicOn {
                            Text("Music Sync is driving the lights. Turn it off to pick effects.")
                                .font(.callout.weight(.medium))
                                .padding(.horizontal, 14).padding(.vertical, 8)
                                .background(.ultraThinMaterial, in: Capsule())
                                .padding(.top, 40)
                        }
                    }
                }
                .padding(26)
            }
            .background(
                ZStack {
                    VisualEffect(material: .underWindowBackground)
                    RadialGradient(colors: [model.isOff ? .clear : AppModel.color(model.shown).opacity(0.2), .clear],
                                   center: .topTrailing, startRadius: 40, endRadius: 700)
                        .animation(.easeInOut(duration: 0.4), value: model.shown.hue)
                }
                .ignoresSafeArea()
            )
        }
        .frame(minWidth: 1080, minHeight: 740)
        .preferredColorScheme(.dark)
    }
}

struct SectionTitle: View {
    let text: String, symbol: String
    init(_ t: String, symbol: String) { text = t; self.symbol = symbol }
    var body: some View {
        Label(text, systemImage: symbol)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
            .tracking(0.6)
    }
}

struct Panel<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(.white.opacity(0.07)))
    }
}

// MARK: - Sidebar

struct Sidebar: View {
    @EnvironmentObject var model: AppModel
    @State private var naming = false
    @State private var newName = ""
    @State private var renaming: Favorite?
    @State private var renameText = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                AppGlyph().frame(width: 34, height: 34)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Keychron Lights").font(.system(size: 17, weight: .bold, design: .rounded))
                    Text("V1 Max lighting").font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(.top, 30)

            StatusPill()

            SectionTitle("Favorites", symbol: "star.fill").padding(.top, 6)

            ScrollView {
                LazyVStack(spacing: 8) {
                    if model.favorites.isEmpty {
                        Text("Save a look you like and it shows up here for one-click switching.")
                            .font(.callout).foregroundStyle(.secondary).padding(.vertical, 8)
                    }
                    ForEach(model.favorites) { f in
                        FavoriteChip(fav: f) { model.applyFavorite(f) }
                            .contextMenu {
                                Button("Apply") { model.applyFavorite(f) }
                                Button("Rename…") { renameText = f.name; renaming = f }
                                Button("Update to Current Look") {
                                    if let i = model.favorites.firstIndex(of: f) { model.favorites[i].lighting = model.lighting }
                                }
                                Divider()
                                Button("Delete", role: .destructive) { model.delete(f) }
                            }
                    }
                }
            }

            Button {
                newName = model.effect.name
                naming = true
            } label: {
                Label("Save Current Look", systemImage: "plus.circle.fill")
                    .frame(maxWidth: .infinity).padding(.vertical, 9)
            }
            .buttonStyle(.plain)
            .background(LinearGradient(colors: [.cyan, .purple], startPoint: .leading, endPoint: .trailing),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .foregroundStyle(.white)
            .font(.system(size: 13, weight: .semibold))
            .padding(.bottom, 18)
        }
        .padding(.horizontal, 16)
        .alert("Save Favorite", isPresented: $naming) {
            TextField("Name", text: $newName)
            Button("Save") { model.saveFavorite(named: newName) }
            Button("Cancel", role: .cancel) {}
        } message: { Text("Give this look a name.") }
        .alert("Rename Favorite", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Name", text: $renameText)
            Button("Rename") { if let f = renaming { model.rename(f, to: renameText) }; renaming = nil }
            Button("Cancel", role: .cancel) { renaming = nil }
        }
    }
}

struct StatusPill: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Circle().fill(color).frame(width: 9, height: 9).shadow(color: color, radius: 5)
                Text(model.status.label).font(.system(size: 12, weight: .medium))
                Spacer()
                if case .connected(_, let w) = model.status {
                    Image(systemName: w ? "antenna.radiowaves.left.and.right" : "cable.connector")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
            switch model.status {
            case .needsPermission:
                Text("macOS blocked access to the keyboard. Allow Keychron Lights in Input Monitoring, then reopen the app.")
                    .font(.caption).foregroundStyle(.secondary)
                Button("Open Privacy Settings") { model.openPrivacySettings() }.controlSize(.small)
            case .dongleOnly:
                Text("Your keyboard is on 2.4 GHz. Its current firmware won't let apps change the lights through the Keychron Link. Plug in the USB-C cable and flip the switch on the back to Cable. Your colors stay after you go back to wireless.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            case .bluetoothOnly:
                Text("Bluetooth can't change the lights on this keyboard. Plug in the USB-C cable and flip the switch on the back to Cable. Your colors stay after you switch back to Bluetooth.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            case .notFound:
                Text("Plug in the keyboard with its USB-C cable (switch on Cable). It connects by itself.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            default: EmptyView()
            }
        }
        .padding(12)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
    var color: Color {
        switch model.status {
        case .connected: return .green
        case .searching: return .yellow
        case .needsPermission, .dongleOnly, .bluetoothOnly: return .orange
        default: return .red
        }
    }
}

struct FavoriteChip: View {
    @EnvironmentObject var model: AppModel
    let fav: Favorite
    let action: () -> Void
    @State private var hover = false
    var body: some View {
        let colors = chipColors
        Button(action: action) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 30, height: 30)
                    .overlay(Image(systemName: Effects.info(fav.lighting.effect).symbol)
                        .font(.system(size: 12, weight: .bold)).foregroundStyle(.white.opacity(0.9)))
                    .shadow(color: colors[0].opacity(0.6), radius: 6)
                VStack(alignment: .leading, spacing: 1) {
                    Text(fav.name).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                    Text(Effects.info(fav.lighting.effect).name).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if fav.lighting == model.lighting && !model.musicOn {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                }
            }
            .padding(8)
            .background(.white.opacity(hover ? 0.10 : 0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
    var chipColors: [Color] {
        let l = fav.lighting
        if l.effect == 0 { return [Color(white: 0.3), Color(white: 0.15)] }
        if !Effects.info(l.effect).usesColor { return [.pink, .purple, .blue] }
        let c = AppModel.color(l)
        return [c, c.opacity(0.55)]
    }
}

// MARK: - Hero

struct HeroCard: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        let l = model.shown
        let colors = previewColors(l)
        let level = l.effect == 0 ? 0.0 : Double(l.brightness) / 255.0
        HStack(spacing: 24) {
            TimelineView(.animation(minimumInterval: 1 / 30, paused: l.effect == 0)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                let speed = Effects.info(l.effect).usesSpeed ? Double(l.speed) / 64 : 1
                GlowBar(colors: colors, phase: model.musicOn ? 0 : t * 0.1 * max(speed, 0.2), level: level,
                        breathing: l.effect == 2)
            }
            .frame(height: 120)
            .animation(.easeOut(duration: 0.1), value: l.brightness)

            VStack(alignment: .trailing, spacing: 10) {
                Text(model.musicOn ? "Music Sync" : (model.isOff ? "Lights Off" : model.effect.name))
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                Text(subtitle).font(.callout).foregroundStyle(.secondary)
                Button { model.togglePower() } label: {
                    Image(systemName: "power")
                        .font(.system(size: 20, weight: .bold))
                        .frame(width: 52, height: 52)
                        .background(model.isOff ? AnyShapeStyle(.white.opacity(0.08))
                                    : AnyShapeStyle(LinearGradient(colors: [.green, .mint], startPoint: .top, endPoint: .bottom)),
                                    in: Circle())
                        .foregroundStyle(model.isOff ? Color.secondary : Color.black)
                        .shadow(color: model.isOff ? .clear : .green.opacity(0.6), radius: 10)
                }
                .buttonStyle(.plain)
                .disabled(model.musicOn)
                .help(model.isOff ? "Turn lights on" : "Turn lights off")
            }
            .frame(width: 260, alignment: .trailing)
        }
        .padding(22)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.08)))
    }
    var subtitle: String {
        if model.musicOn { return model.musicStyle.blurb }
        if model.isOff { return "Tap the power button to turn them back on" }
        let l = model.lighting
        var parts = ["Brightness \(l.brightness * 100 / 255)%"]
        if model.effect.usesSpeed { parts.append("Speed \(l.speed * 100 / 255)%") }
        if model.effect.usesColor { parts.append("#\(model.hex)") }
        return parts.joined(separator: " · ")
    }
}

/// Abstract glowing light bar used as the live preview.
struct GlowBar: View {
    let colors: [Color]
    let phase: Double
    let level: Double
    let breathing: Bool
    var body: some View {
        let pulse = breathing ? (0.55 + 0.45 * sin(phase * 3)) : 1
        let a = max(0.08, level * pulse)
        GeometryReader { geo in
            let w = geo.size.width
            let grad = LinearGradient(colors: colors + colors, startPoint: .leading, endPoint: .trailing)
            let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
            ZStack {
                shape.fill(Color.black.opacity(0.55))
                Rectangle()
                    .fill(grad)
                    .frame(width: w * 2, height: geo.size.height)
                    .offset(x: -w * CGFloat(phase.truncatingRemainder(dividingBy: 1)) + w / 2)
                    .opacity(a)
                    .blur(radius: 18)
                    .frame(width: w, height: geo.size.height)
                HStack(spacing: 6) {
                    ForEach(0..<16, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 4).fill(.white.opacity(0.06)).frame(height: 26)
                    }
                    Circle().fill(.white.opacity(0.08)).frame(width: 34, height: 34)   // the V1 Max knob
                }
                .padding(.horizontal, 18)
            }
            .frame(width: w, height: geo.size.height)
            .clipShape(shape)
            .overlay(shape.strokeBorder(.white.opacity(0.08)))
            .shadow(color: (colors.first ?? .clear).opacity(a * 0.8), radius: 24, y: 8)
        }
    }
}

// MARK: - Music

struct MusicPanel: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        Panel {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    SectionTitle("Music Sync", symbol: "music.note")
                    Spacer()
                    Meter(level: model.meter, color: AppModel.color(model.shown)).frame(width: 140, height: 14)
                    Toggle("", isOn: $model.musicOn).toggleStyle(.switch).labelsHidden()
                }
                HStack(spacing: 12) {
                    ForEach(MusicStyle.allCases) { s in
                        let sel = model.musicStyle == s
                        Button { model.musicStyle = s; if !model.musicOn { model.musicOn = true } } label: {
                            HStack(spacing: 10) {
                                Image(systemName: s.symbol).font(.system(size: 18, weight: .semibold))
                                    .frame(width: 36, height: 36)
                                    .background(LinearGradient(colors: styleColors(s), startPoint: .topLeading, endPoint: .bottomTrailing),
                                                in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .foregroundStyle(.white)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(s.name).font(.system(size: 13, weight: .semibold))
                                    Text(s.blurb).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity)
                            .background(.white.opacity(sel && model.musicOn ? 0.13 : 0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(sel && model.musicOn ? AnyShapeStyle(LinearGradient(colors: styleColors(s), startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(Color.white.opacity(0.06)), lineWidth: sel && model.musicOn ? 2 : 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                Text(model.musicOn ? "Listening to your Mac's sound (it never touches your music or mic). Brightness max = your Brightness slider."
                                   : "Makes the keyboard pulse to whatever your Mac is playing: Apple Music, Spotify, YouTube, games…")
                    .font(.caption).foregroundStyle(.secondary)
                if let m = model.musicMessage {
                    HStack(alignment: .top) {
                        Label(m, systemImage: "exclamationmark.triangle.fill").font(.caption).foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                        Button("Open Settings") { model.openAudioPrivacy() }.controlSize(.small)
                    }
                }
            }
        }
    }
    func styleColors(_ s: MusicStyle) -> [Color] {
        switch s {
        case .pulse: return [AppModel.color(model.lighting), AppModel.color(model.lighting).opacity(0.5)]
        case .rainbow: return [.pink, .orange, .cyan]
        case .beatJump: return [.purple, .blue, .mint]
        }
    }
}

struct Meter: View {
    let level: Float
    let color: Color
    var body: some View {
        GeometryReader { g in
            HStack(spacing: 3) {
                ForEach(0..<12, id: \.self) { i in
                    let on = Float(i) / 12 < level
                    RoundedRectangle(cornerRadius: 2)
                        .fill(on ? color : .white.opacity(0.08))
                        .shadow(color: on ? color.opacity(0.7) : .clear, radius: 3)
                }
            }
            .frame(width: g.size.width, height: g.size.height)
            .animation(.easeOut(duration: 0.1), value: level)
        }
    }
}

// MARK: - Effects grid

struct EffectGrid: View {
    @EnvironmentObject var model: AppModel
    let cols = [GridItem(.adaptive(minimum: 132, maximum: 200), spacing: 12)]
    var body: some View {
        LazyVGrid(columns: cols, spacing: 12) {
            ForEach(Effects.all) { e in
                EffectCard(effect: e, selected: model.lighting.effect == e.id) { model.select(effect: e.id) }
            }
        }
    }
}

struct EffectCard: View {
    @EnvironmentObject var model: AppModel
    let effect: EffectInfo
    let selected: Bool
    let action: () -> Void
    @State private var hover = false
    var body: some View {
        var l = model.lighting; l.effect = effect.id
        let colors = previewColors(l)
        return Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                TimelineView(.animation(minimumInterval: 1 / 24, paused: !(selected || hover))) { tl in
                    EffectThumb(motif: effect.motif, colors: colors, t: tl.date.timeIntervalSinceReferenceDate)
                }
                .frame(height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                HStack(spacing: 6) {
                    Image(systemName: effect.symbol).font(.system(size: 11, weight: .semibold))
                    Text(effect.name).font(.system(size: 12, weight: .semibold)).lineLimit(1)
                }
                .foregroundStyle(selected ? .white : .primary.opacity(0.85))
            }
            .padding(9)
            .background(.white.opacity(selected ? 0.12 : (hover ? 0.08 : 0.04)), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(selected ? AnyShapeStyle(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                                           : AnyShapeStyle(Color.white.opacity(0.06)), lineWidth: selected ? 2 : 1)
            )
            .shadow(color: selected ? (colors.first ?? .clear).opacity(0.45) : .clear, radius: 12)
            .scaleEffect(hover ? 1.02 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: hover)
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .help(effect.motif == .custom ? "Shows the per-key / mixed lighting you set up in Keychron Launcher" : effect.name)
    }
}

/// Small animated preview per effect.
struct EffectThumb: View {
    let motif: Motif
    let colors: [Color]
    let t: Double
    var body: some View {
        Canvas { ctx, size in
            let w = Double(size.width), h = Double(size.height)
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black.opacity(0.6)))
            let shading = GraphicsContext.Shading.linearGradient(Gradient(colors: colors), startPoint: .zero, endPoint: CGPoint(x: w, y: h))
            let p = t.truncatingRemainder(dividingBy: 4) / 4
            switch motif {
            case .bands:
                for i in 0..<6 {
                    let x = (Double(i) / 6 + p).truncatingRemainder(dividingBy: 1) * w
                    ctx.fill(Path(roundedRect: CGRect(x: x - 6, y: 6, width: 12, height: h - 12), cornerRadius: 4), with: shading)
                }
            case .solid, .breathe, .off:
                ctx.opacity = motif == .breathe ? 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 2)) : (motif == .off ? 0.2 : 1)
                ctx.fill(Path(roundedRect: CGRect(x: 6, y: 6, width: w - 12, height: h - 12), cornerRadius: 8), with: shading)
            case .rings, .splash:
                for i in 0..<3 {
                    let r = ((p * (motif == .splash ? 2 : 1) + Double(i) / 3).truncatingRemainder(dividingBy: 1)) * w * 0.6
                    ctx.opacity = 1 - r / (w * 0.6)
                    ctx.stroke(Path(ellipseIn: CGRect(x: w / 2 - r, y: h / 2 - r, width: r * 2, height: r * 2)), with: shading, lineWidth: 4)
                }
            case .spiral:
                for k in 0..<10 {
                    let a = t * 2 + Double(k) * .pi / 5
                    let len = min(w, h) * 0.42
                    var path = Path()
                    path.move(to: CGPoint(x: w / 2, y: h / 2))
                    path.addLine(to: CGPoint(x: w / 2 + cos(a) * len * 1.6, y: h / 2 + sin(a) * len))
                    ctx.opacity = Double(k + 1) / 10
                    ctx.stroke(path, with: shading, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                }
            case .dots:
                for i in 0..<14 {
                    let x = Double((i * 37) % 100) / 100 * w, y = Double((i * 53) % 100) / 100 * h
                    ctx.opacity = 0.5 + 0.5 * sin(t * 3 + Double(i))
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 3, y: y - 3, width: 6, height: 6)), with: shading)
                }
            case .rain:
                for i in 0..<10 {
                    let x = Double(i) / 10 * w + 4
                    let y = ((p * 2 + Double((i * 7) % 10) / 10).truncatingRemainder(dividingBy: 1)) * h
                    ctx.fill(Path(roundedRect: CGRect(x: x, y: y - 10, width: 3, height: 14), cornerRadius: 1.5), with: .color(.green))
                }
            case .heat:
                for i in 0..<8 {
                    let hh = (0.3 + 0.7 * (0.5 + 0.5 * sin(t * 2 + Double(i) * 0.6))) * (h - 12)
                    ctx.fill(Path(roundedRect: CGRect(x: 6 + Double(i) * (w - 12) / 8, y: h - 6 - hh, width: (w - 12) / 8 - 3, height: hh), cornerRadius: 2),
                             with: .linearGradient(Gradient(colors: [.red, .orange, .yellow]), startPoint: CGPoint(x: 0, y: h), endPoint: .zero))
                }
            case .reactive:
                for i in 0..<5 {
                    let x = 10 + Double(i) * (w - 20) / 5
                    let on = sin(t * 4 + Double(i * 2)) > 0.6
                    ctx.opacity = on ? 1 : 0.15
                    ctx.fill(Path(roundedRect: CGRect(x: x, y: h / 2 - 9, width: (w - 20) / 5 - 4, height: 18), cornerRadius: 3), with: shading)
                }
            case .custom:
                for r in 0..<3 { for c in 0..<8 {
                    let hue = (Double(c + r * 3) / 12 + p * 0.25).truncatingRemainder(dividingBy: 1)
                    ctx.fill(Path(roundedRect: CGRect(x: 6 + Double(c) * (w - 12) / 8, y: 6 + Double(r) * (h - 12) / 3, width: (w - 12) / 8 - 3, height: (h - 12) / 3 - 3), cornerRadius: 2),
                             with: .color(Color(hue: hue, saturation: 0.8, brightness: 1)))
                } }
            }
        }
    }
}

// MARK: - Color

struct ColorPanel: View {
    @EnvironmentObject var model: AppModel
    @State private var hexText = ""
    var body: some View {
        Panel {
            VStack(alignment: .leading, spacing: 14) {
                SectionTitle("Color", symbol: "paintpalette.fill")
                if !model.isOff && !model.effect.usesColor {
                    Label("This effect makes its own colors. Your color is used by Solid, Breathing, Reactive and Music Sync.", systemImage: "info.circle")
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                HStack { Spacer(); ColorWheel().frame(width: 200, height: 200); Spacer() }
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 8, style: .continuous).fill(model.currentColor)
                        .frame(width: 34, height: 28).shadow(color: model.currentColor.opacity(0.7), radius: 6)
                    TextField("Hex", text: $hexText, onCommit: { if !model.setHex(hexText) { hexText = model.hex } })
                        .textFieldStyle(.roundedBorder).font(.system(.body, design: .monospaced)).frame(width: 90)
                    ColorPicker("", selection: Binding(get: { model.currentColor }, set: { c in
                        if let n = NSColor(c).usingColorSpace(.sRGB) {
                            model.setRGB(Int(n.redComponent * 255), Int(n.greenComponent * 255), Int(n.blueComponent * 255))
                        }
                    }), supportsOpacity: false).labelsHidden()
                    Spacer()
                }
                .onAppear { hexText = model.hex }
                .onChange(of: model.hex) { _, v in hexText = v }
                Swatches()
            }
        }
    }
}

struct Swatches: View {
    @EnvironmentObject var model: AppModel
    // (QMK hue 0-255, sat 0-255)
    static let list: [(String, Int, Int)] = [("Red", 0, 255), ("Orange", 21, 255), ("Yellow", 43, 255), ("Green", 85, 255),
                                              ("Cyan", 128, 255), ("Blue", 170, 255), ("Purple", 191, 255), ("Pink", 222, 200), ("White", 0, 0)]
    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<Self.list.count, id: \.self) { i in
                let s = Self.list[i]
                let sel = model.lighting.hue == s.1 && model.lighting.sat == s.2
                Button { var l = model.lighting; l.hue = s.1; l.sat = s.2; model.lighting = l } label: {
                    Circle().fill(Color(hue: Double(s.1) / 255, saturation: Double(s.2) / 255, brightness: 1))
                        .frame(width: 24, height: 24)
                        .overlay(Circle().strokeBorder(.white.opacity(sel ? 0.95 : 0.15), lineWidth: sel ? 2.5 : 1))
                        .scaleEffect(sel ? 1.12 : 1)
                }
                .buttonStyle(.plain).help(s.0)
            }
        }
        .animation(.spring(response: 0.25), value: model.lighting.hue)
    }
}

struct ColorWheel: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let r = size / 2
            let hue = Double(model.lighting.hue) / 255, sat = Double(model.lighting.sat) / 255
            let angle = hue * 2 * .pi
            let knob = CGPoint(x: r + cos(angle) * sat * r, y: r - sin(angle) * sat * r)
            ZStack {
                Circle().fill(AngularGradient(gradient: Gradient(colors: (0...12).map {
                    Color(hue: 1 - Double($0) / 12, saturation: 1, brightness: 1) }), center: .center, angle: .degrees(0)))
                Circle().fill(RadialGradient(colors: [.white, .white.opacity(0)], center: .center, startRadius: 0, endRadius: r))
                Circle().strokeBorder(.white.opacity(0.15), lineWidth: 1)
                Circle().fill(model.currentColor).frame(width: 26, height: 26)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                    .shadow(color: .black.opacity(0.5), radius: 4)
                    .position(knob)
            }
            .frame(width: size, height: size)
            .shadow(color: model.currentColor.opacity(0.35), radius: 20)
            .contentShape(Circle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                let dx = v.location.x - r, dy = r - v.location.y
                let s = min(1, sqrt(dx * dx + dy * dy) / r)
                var h = atan2(dy, dx) / (2 * .pi); if h < 0 { h += 1 }
                model.setHS(h, s)
            })
        }
    }
}

// MARK: - Tuning

struct TuningPanel: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        Panel {
            VStack(alignment: .leading, spacing: 16) {
                SectionTitle("Tuning", symbol: "slider.horizontal.3")
                SliderRow(title: "Brightness", symbol: "sun.max.fill", value: Binding(
                    get: { Double(model.lighting.brightness) },
                    set: { model.lighting.brightness = Int($0.rounded()) }), enabled: !model.isOff)
                SliderRow(title: "Speed", symbol: "hare.fill", value: Binding(
                    get: { Double(model.lighting.speed) },
                    set: { model.lighting.speed = Int($0.rounded()) }), enabled: !model.isOff && model.effect.usesSpeed)
                Text("Changes go to the keyboard right away and are remembered on it a few seconds later.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct SliderRow: View {
    let title: String, symbol: String
    @Binding var value: Double
    let enabled: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(title, systemImage: symbol).font(.system(size: 12, weight: .medium))
                Spacer()
                Text("\(Int(value * 100 / 255))%")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary).monospacedDigit()
            }
            Slider(value: $value, in: 0...255, step: 1)
        }
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
    }
}

/// Small app glyph used in the sidebar header (mirrors the app icon).
struct AppGlyph: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color(white: 0.1))
            HStack(spacing: 3) {
                VStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { row in
                        HStack(spacing: 3) {
                            ForEach(0..<2, id: \.self) { col in
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color(hue: 0.45 + Double(row * 2 + col) / 12, saturation: 0.85, brightness: 1))
                                    .frame(width: 6, height: 6)
                            }
                        }
                    }
                }
                Circle().strokeBorder(Color.cyan, lineWidth: 2).frame(width: 10, height: 10)
            }
        }
        .shadow(color: .cyan.opacity(0.5), radius: 6)
    }
}
