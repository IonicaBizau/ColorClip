import AppKit
import SwiftUI

@main
struct ColorClipApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            ContentView()
                .environmentObject(appDelegate.pickerState)
                .environmentObject(appDelegate.colorStore)
                .environmentObject(appDelegate.settings)
        } label: {
            MenuBarLabel()
                .environmentObject(appDelegate.pickerState)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    let pickerState = PickerState()
    let colorStore = ColorStore()
    let settings = AppSettings()

    private let hotkey = HotkeyManager()

    /// Keeps the sampler alive while the loupe is on screen.
    private var sampler: NSColorSampler?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Run as a background agent (no Dock icon / app menu).
        NSApp.setActivationPolicy(.accessory)

        if let last = colorStore.lastHex, let color = HexUtils.color(fromHex: last) {
            pickerState.setColor(color, format: settings.format)
        }

        hotkey.onTrigger = { [weak self] in self?.pickColor() }
        hotkey.register(settings.hotkey)
        settings.onHotkeyChange = { [weak self] key in self?.hotkey.register(key) }
    }

    /// Opens macOS's native eyedropper loupe, then copies the picked color.
    func pickColor() {
        guard sampler == nil else { return }

        // The MenuBarExtra popover is a key window that swallows the sampler.
        // Dismiss it and activate the app first, otherwise the loupe never appears.
        dismissMenuBarPanel()
        NSApp.activate(ignoringOtherApps: true)

        pickerState.isPicking = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            guard let self else { return }
            let sampler = NSColorSampler()
            self.sampler = sampler
            sampler.show { [weak self] color in
                guard let self else { return }
                DispatchQueue.main.async {
                    self.sampler = nil
                    
                    self.pickerState.isPicking = false
                    guard let color = color else { return }
                    let srgb = color.usingColorSpace(.sRGB) ?? color
                    self.pickerState.setColor(srgb, format: self.settings.format)
                    self.colorStore.add(HexUtils.hexString(from: srgb))
                    self.copyToClipboard(self.settings.format.string(from: srgb))
                }
            }
        }
    }

    private func dismissMenuBarPanel() {
        for window in NSApp.windows where window.isVisible {
            let name = String(describing: type(of: window))
            if name.contains("MenuBarExtra") || name.contains("NSPopover")
                || name.contains("NSStatusBarWindow") || window.level == .popUpMenu
            {
                window.resignKey()
                window.orderOut(nil)
            }
        }
    }

    private func copyToClipboard(_ string: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(string, forType: .string)
    }
}

/// The colored circle shown in the menu bar — reflects the last picked color.
struct MenuBarLabel: View {
    @EnvironmentObject var pickerState: PickerState

    var body: some View {
        Image(nsImage: menuBarIcon(color: pickerState.color))
            .help("ColorClip")
    }
}

private func menuBarIcon(color: NSColor) -> NSImage {
    let size = NSSize(width: 16, height: 16)
    let image = NSImage(size: size, flipped: false) { rect in
        // Neutral ring keeps the swatch legible on light & dark menu bars,
        // without any highlight gloss on top of the color.
        NSColor.secondaryLabelColor.withAlphaComponent(0.55).setFill()
        NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1)).fill()

        color.setFill()
        NSBezierPath(ovalIn: rect.insetBy(dx: 2.5, dy: 2.5)).fill()
        return true
    }
    image.isTemplate = false
    return image
}
