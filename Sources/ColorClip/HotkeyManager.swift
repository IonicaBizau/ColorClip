import Carbon.HIToolbox

/// Registers a system-wide hotkey via Carbon so it works from any app
/// without an Accessibility permission (unlike event taps).
final class HotkeyManager {
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?

    var onTrigger: (() -> Void)?

    /// Registers (or re-registers) the given shortcut.
    func register(_ hotkey: Hotkey) {
        unregisterHotKey()
        installHandlerIfNeeded()

        let id = EventHotKeyID(signature: HotkeyManager.signature, id: 1)
        var ref: EventHotKeyRef?
        RegisterEventHotKey(
            hotkey.keyCode,
            hotkey.modifiers,
            id,
            GetApplicationEventTarget(),
            0,
            &ref
        )
        hotKeyRef = ref
    }

    private func installHandlerIfNeeded() {
        guard eventHandler == nil else { return }
        var spec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(
            GetApplicationEventTarget(),
            HotkeyManager.handleEvent,
            1,
            &spec,
            selfPtr,
            &eventHandler
        )
    }

    private func unregisterHotKey() {
        if let ref = hotKeyRef { UnregisterEventHotKey(ref) }
        hotKeyRef = nil
    }

    func unregister() {
        unregisterHotKey()
        if let handler = eventHandler { RemoveEventHandler(handler) }
        eventHandler = nil
    }

    deinit { unregister() }

    // MARK: - Carbon bridging

    private static let signature: OSType = {
        // "CHOM"
        let bytes: [UInt8] = [0x43, 0x48, 0x4F, 0x4D]
        var value: OSType = 0
        for byte in bytes { value = (value << 8) | OSType(byte) }
        return value
    }()

    private static let handleEvent: @convention(c) (
        EventHandlerCallRef?, EventRef?, UnsafeMutableRawPointer?
    ) -> OSStatus = { _, _, userData in
        guard let userData = userData else { return noErr }
        let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
        DispatchQueue.main.async { manager.onTrigger?() }
        return noErr
    }
}
