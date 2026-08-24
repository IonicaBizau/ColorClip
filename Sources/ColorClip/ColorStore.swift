import AppKit
import Carbon.HIToolbox
import ServiceManagement

/// Holds the currently picked color + code string.
final class PickerState: ObservableObject {
    @Published var color: NSColor
    @Published var code: String
    @Published var isPicking = false

    init() {
        let c = NSColor(srgbRed: 0.31, green: 0.55, blue: 0.97, alpha: 1)
        self.color = c
        self.code = HexUtils.hexString(from: c)
    }

    func setColor(_ color: NSColor, format: ColorFormat) {
        self.color = color
        self.code = format.string(from: color)
    }

    func refresh(format: ColorFormat) {
        self.code = format.string(from: color)
    }
}

/// Persists the most recent picked colors (as HEX strings) in UserDefaults.
final class ColorStore: ObservableObject {
    @Published private(set) var recent: [String] = []

    private let key = "colorclip.recentColors"
    private let max = 8

    init() {
        load()
    }

    var lastHex: String? { recent.first }

    func add(_ hex: String) {
        recent.removeAll { $0.uppercased() == hex.uppercased() }
        recent.insert(hex.uppercased(), at: 0)
        if recent.count > max { recent = Array(recent.prefix(max)) }
        save()
    }

    private func load() {
        let stored = UserDefaults.standard.stringArray(forKey: key)
        recent = (stored ?? []).map { $0.uppercased() }
    }

    private func save() {
        UserDefaults.standard.set(recent, forKey: key)
    }
}

/// Launch-at-login, output format, and the global shortcut.
final class AppSettings: ObservableObject {
    private let loginKey = "colorclip.launchAtLogin"
    private let formatKey = "colorclip.format"
    private let keyCodeKey = "colorclip.hotkey.keyCode"
    private let modifiersKey = "colorclip.hotkey.modifiers"

    /// Called whenever the shortcut changes so the manager can re-register.
    var onHotkeyChange: ((Hotkey) -> Void)?

    @Published var launchAtLogin: Bool {
        didSet {
            UserDefaults.standard.set(launchAtLogin, forKey: loginKey)
            if launchAtLogin {
                try? SMAppService.mainApp.register()
            } else {
                try? SMAppService.mainApp.unregister()
            }
        }
    }

    @Published var format: ColorFormat {
        didSet { UserDefaults.standard.set(format.rawValue, forKey: formatKey) }
    }

    @Published var hotkey: Hotkey {
        didSet {
            UserDefaults.standard.set(Int(hotkey.keyCode), forKey: keyCodeKey)
            UserDefaults.standard.set(Int(hotkey.modifiers), forKey: modifiersKey)
            onHotkeyChange?(hotkey)
        }
    }

    init() {
        let defaults = UserDefaults.standard
        self.launchAtLogin = SMAppService.mainApp.status == .enabled
        self.format = ColorFormat(rawValue: defaults.string(forKey: formatKey) ?? "") ?? .hex

        if defaults.object(forKey: keyCodeKey) != nil,
           defaults.object(forKey: modifiersKey) != nil
        {
            self.hotkey = Hotkey(
                keyCode: UInt32(defaults.integer(forKey: keyCodeKey)),
                modifiers: UInt32(defaults.integer(forKey: modifiersKey))
            )
        } else {
            self.hotkey = .default
        }
    }
}
