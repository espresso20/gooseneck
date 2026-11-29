import Carbon.HIToolbox

// Global hotkey via Carbon RegisterEventHotKey. Needs no Accessibility permission.
final class HotKey {
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private let handler: () -> Void

    init(keyCode: UInt32, modifiers: UInt32, handler: @escaping () -> Void) {
        self.handler = handler

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                      eventKind: UInt32(kEventHotKeyPressed))
        // The C callback gets self back through userData. Only one hotkey is registered, so no lookup table.
        let userData = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(),
                            { _, _, userData in
                                guard let userData else { return OSStatus(eventNotHandledErr) }
                                let hotKey = Unmanaged<HotKey>.fromOpaque(userData).takeUnretainedValue()
                                DispatchQueue.main.async {
                                    hotKey.handler()
                                }
                                return noErr
                            },
                            1, &eventType, userData, &eventHandlerRef)

        let hotKeyID = EventHotKeyID(signature: OSType(0x474E4B53), id: 1) // 'GNKS'
        RegisterEventHotKey(keyCode, modifiers, hotKeyID,
                            GetApplicationEventTarget(), 0, &hotKeyRef)
    }

    deinit {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
        }
    }
}
