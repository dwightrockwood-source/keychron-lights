import Foundation

enum Motif { case off, solid, breathe, bands, spiral, rings, dots, rain, heat, reactive, splash, custom }

struct EffectInfo: Identifiable, Equatable {
    let id: Int            // VIA rgb_matrix effect number on the V1 Max
    let name: String
    let symbol: String
    let usesColor: Bool    // the keyboard uses your chosen color for this one
    let usesSpeed: Bool
    let motif: Motif
}

/// The V1 Max's lighting effects, numbered exactly like Keychron's own VIA file for it.
enum Effects {
    static let all: [EffectInfo] = [
        .init(id: 1,  name: "Solid Color",        symbol: "square.fill",                usesColor: true,  usesSpeed: false, motif: .solid),
        .init(id: 2,  name: "Breathing",          symbol: "wind",                       usesColor: true,  usesSpeed: true,  motif: .breathe),
        .init(id: 3,  name: "Band Spiral",        symbol: "hurricane",                  usesColor: true,  usesSpeed: true,  motif: .spiral),
        .init(id: 4,  name: "Cycle All",          symbol: "arrow.triangle.2.circlepath",usesColor: false, usesSpeed: true,  motif: .breathe),
        .init(id: 5,  name: "Rainbow Wave",       symbol: "arrow.left.and.right",       usesColor: false, usesSpeed: true,  motif: .bands),
        .init(id: 6,  name: "Cycle Up Down",      symbol: "arrow.up.and.down",          usesColor: false, usesSpeed: true,  motif: .bands),
        .init(id: 7,  name: "Chevron",            symbol: "chevron.right.2",            usesColor: false, usesSpeed: true,  motif: .bands),
        .init(id: 8,  name: "Cycle Out In",       symbol: "circle.circle",              usesColor: false, usesSpeed: true,  motif: .rings),
        .init(id: 9,  name: "Out In Dual",        symbol: "circle.grid.2x1",            usesColor: false, usesSpeed: true,  motif: .rings),
        .init(id: 10, name: "Pinwheel",           symbol: "fanblades.fill",             usesColor: false, usesSpeed: true,  motif: .spiral),
        .init(id: 11, name: "Cycle Spiral",       symbol: "tornado",                    usesColor: false, usesSpeed: true,  motif: .spiral),
        .init(id: 12, name: "Dual Beacon",        symbol: "light.beacon.max",           usesColor: false, usesSpeed: true,  motif: .spiral),
        .init(id: 13, name: "Rainbow Beacon",     symbol: "rays",                       usesColor: false, usesSpeed: true,  motif: .spiral),
        .init(id: 14, name: "Raindrops",          symbol: "drop.fill",                  usesColor: false, usesSpeed: true,  motif: .dots),
        .init(id: 15, name: "Pixel Rain",         symbol: "square.grid.3x3.fill",       usesColor: false, usesSpeed: true,  motif: .dots),
        .init(id: 16, name: "Typing Heatmap",     symbol: "flame.fill",                 usesColor: false, usesSpeed: true,  motif: .heat),
        .init(id: 17, name: "Digital Rain",       symbol: "cloud.rain.fill",            usesColor: false, usesSpeed: true,  motif: .rain),
        .init(id: 18, name: "Reactive",           symbol: "hand.tap.fill",              usesColor: true,  usesSpeed: true,  motif: .reactive),
        .init(id: 19, name: "Reactive Wide",      symbol: "hand.point.up.braille.fill", usesColor: true,  usesSpeed: true,  motif: .reactive),
        .init(id: 20, name: "Reactive Nexus",     symbol: "plus.viewfinder",            usesColor: true,  usesSpeed: true,  motif: .reactive),
        .init(id: 21, name: "Splash",             symbol: "drop.triangle.fill",         usesColor: false, usesSpeed: true,  motif: .splash),
        .init(id: 22, name: "Solid Splash",       symbol: "drop.circle.fill",           usesColor: true,  usesSpeed: true,  motif: .splash),
        .init(id: 23, name: "Per-Key (Launcher)", symbol: "keyboard.fill",              usesColor: false, usesSpeed: false, motif: .custom),
        .init(id: 24, name: "Mix (Launcher)",     symbol: "square.split.2x2.fill",      usesColor: false, usesSpeed: false, motif: .custom),
    ]
    static let off = EffectInfo(id: 0, name: "Lights Off", symbol: "power", usesColor: false, usesSpeed: false, motif: .off)
    static func info(_ id: Int) -> EffectInfo { id == 0 ? off : (all.first { $0.id == id } ?? all[0]) }
}
