import AppKit
import SwiftUI

/// The popover panel shown when the menu bar icon is clicked.
struct ContentView: View {
    @EnvironmentObject var pickerState: PickerState
    @EnvironmentObject var colorStore: ColorStore
    @EnvironmentObject var settings: AppSettings

    @State private var copied = false

    var body: some View {
        VStack(spacing: 13) {
            hero
            pickHint
            codeSection
            formatSection
            recentSection
            Divider().opacity(0.12)
            footer
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .frame(width: 276)
    }

    // MARK: Hero color circle + eyedropper trigger

    private var hero: some View {
        ZStack {
            // Soft colored glow that bleeds beyond the circle.
            Circle()
                .fill(Color(nsColor: pickerState.color).opacity(0.45))
                .frame(width: 132, height: 132)
                .blur(radius: 22)

            Circle()
                .fill(Color(nsColor: pickerState.color))
                .frame(width: 96, height: 96)
                .overlay(Circle().stroke(Color.white.opacity(0.22), lineWidth: 1))
                .shadow(color: Color(nsColor: pickerState.color).opacity(0.5),
                        radius: 14, y: 6)

            if copied {
                Text("Copied")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 0.5))
                    .transition(.scale.combined(with: .opacity))
            }

        }
        .frame(height: 120)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: pickerState.color)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: copied)
    }

    /// Instructs the user to use the global shortcut (a click inside the popover
    /// can't launch the loupe reliably — the panel owns the event loop).
    private var pickHint: some View {
        HStack(spacing: 7) {
            Image(systemName: "eyedropper.halffull")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.accentColor)
            Text("Press")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Text(settings.hotkey.display)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(.primary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(Color.primary.opacity(0.10))
                )
            Text("to pick")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.10), lineWidth: 0.5))
    }

    // MARK: Color code readout (click to copy)

    private var codeSection: some View {
        Button {
            copyCode(pickerState.code)
        } label: {
            VStack(spacing: 5) {
                HStack(spacing: 7) {
                    Circle()
                        .fill(Color(nsColor: pickerState.color))
                        .frame(width: 9, height: 9)
                        .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 0.5))
                    Text(pickerState.code)
                        .font(.system(size: 15, weight: .semibold, design: .monospaced))
                        .tracking(1)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(.primary)
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 0.5))

                Text("click to copy")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: pickerState.code)
    }

    // MARK: Format picker

    private var formatSection: some View {
        Picker("", selection: $settings.format) {
            ForEach(ColorFormat.allCases) { format in
                Text(format.label).tag(format)
            }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .controlSize(.small)
        .frame(width: 110)
        .onChange(of: settings.format) { newValue in
            pickerState.refresh(format: newValue)
        }
    }

    // MARK: Recent colors

    private var recentSection: some View {
        Group {
            if colorStore.recent.isEmpty {
                Text("recent colors appear here")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                    .frame(height: 24)
            } else {
                HStack(spacing: 9) {
                    ForEach(Array(colorStore.recent.prefix(8)), id: \.self) { hex in
                        Button {
                            if let color = HexUtils.color(fromHex: hex) {
                                copyCode(settings.format.string(from: color))
                            }
                        } label: {
                            Circle()
                                .fill(Color(nsColor: HexUtils.color(fromHex: hex) ?? .black))
                                .frame(width: 20, height: 20)
                                .overlay(
                                    Circle().stroke(Color.white.opacity(0.18), lineWidth: 0.5)
                                )
                                .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                        }
                        .buttonStyle(.plain)
                        .help(hex)
                    }
                    Spacer(minLength: 0)
                }
                .frame(height: 24)
            }
        }
    }

    // MARK: Footer

    private var footer: some View {
        VStack(spacing: 9) {
            HStack {
                Text("Shortcut")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                Spacer()
                HotkeyRecorderView(hotkey: $settings.hotkey)
            }

            HStack {
                Toggle(isOn: $settings.launchAtLogin) {
                    Text("Launch at login")
                }
                .toggleStyle(.switch)
                .controlSize(.mini)

                Spacer()

                Button("Quit") {
                    NSApp.terminate(nil)
                }
                .buttonStyle(.plain)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            }
            .font(.system(size: 11))

            HStack(spacing: 3) {
                Text("</>")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.tertiary)
                Text("with ♥ by")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                Link("Ionică Bizău", destination: URL(string: "https://github.com/ionicabizau")!)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
            }
            .padding(.top, 1)
        }
    }

    // MARK: Actions


    private func copyCode(_ code: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(code, forType: .string)

        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            copied = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            withAnimation(.easeInOut(duration: 0.25)) {
                copied = false
            }
        }
    }
}
