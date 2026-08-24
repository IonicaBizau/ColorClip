import AppKit
import SwiftUI

/// Click to record a new global shortcut; press any modifier + key combo.
struct HotkeyRecorderView: View {
    @Binding var hotkey: Hotkey
    @State private var recording = false
    @State private var monitor: Any?

    var body: some View {
        Button {
            recording ? stop() : start()
        } label: {
            Text(recording ? "Press keys…" : hotkey.display)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(recording ? Color.accentColor : .secondary)
                .frame(minWidth: 62)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.primary.opacity(recording ? 0.14 : 0.07))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(recording ? Color.accentColor.opacity(0.6)
                                          : Color.white.opacity(0.10), lineWidth: 0.8)
                )
        }
        .buttonStyle(.plain)
        .help("Click, then press the new shortcut")
        .onDisappear { stop() }
    }

    private func start() {
        recording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { event in
            if event.keyCode == 53 { // Escape cancels
                stop()
                return nil
            }
            if let new = Hotkey.from(event: event) {
                hotkey = new
                stop()
                return nil
            }
            return nil
        }
    }

    private func stop() {
        recording = false
        if let monitor = monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}
