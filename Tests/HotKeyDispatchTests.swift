import AppKit
import Carbon.HIToolbox

@main
@MainActor
struct HotKeyDispatchTests {
    static var failures = 0
    static var checks = 0

    static func check(_ name: String, _ value: Bool) {
        checks += 1
        if !value { failures += 1; print("FAIL \(name)") }
    }

    static func main() {
        for includesShift in [false, true] { dispatch(includesShift: includesShift) }
        allowance()
        crossProcess()
        externalConflicts()
        plainCommandCharactersNeverRegister()
        print("\(checks) dispatch checks; \(failures) failures")
        if failures > 0 { exit(1) }
    }

    static func externalConflicts() {
        let domain = "tachy.hotkey-dispatch-test.\(UUID())"
        let defaults = UserDefaults(suiteName: domain)!
        defer { defaults.removePersistentDomain(forName: domain) }
        let manager = HotKeyManager(defaults: defaults)
        let center = HotKeyCenter.current!
        let shortcut = KeyShortcut(carbonKeyCode: kVK_Space, carbonModifiers: cmdKey)
        let binding = HotKeyBinding.combo(shortcut)
        center.reservedShortcuts.insert(shortcut)
        check(
            "onboarding rejects an external combination",
            manager.conflictOwner(of: binding, excluding: .togglePalette, includingExternal: true) != nil)
        check(
            "existing recorders retain their local conflict policy",
            manager.conflictOwner(of: binding, excluding: .togglePalette) == nil)
        manager.setBinding(binding, for: .command(.sample))
        check(
            "a known Tachy owner takes precedence",
            manager.conflictOwner(of: binding, excluding: .togglePalette, includingExternal: true)
                == manager.displayName(of: .command(.sample)))
        manager.setBinding(nil, for: .command(.sample))
        center.reservedShortcuts.remove(shortcut)
        check(
            "onboarding can offer the combination again when it is cleared",
            manager.conflictOwner(of: binding, excluding: .togglePalette, includingExternal: true) == nil)
        manager.startListening(for: .togglePalette)
        check("onboarding's listener reports its action", manager.recordingAction == .togglePalette)
        manager.recordingAction = nil
        check("clearing the action ends the listener", manager.recordingAction == nil)
    }

    static func dispatch(includesShift: Bool) {
        let domain = "tachy.hotkey-dispatch-test.\(UUID())"
        let defaults = UserDefaults(suiteName: domain)!
        defer { defaults.removePersistentDomain(forName: domain) }
        let manager = HotKeyManager(defaults: defaults)
        let center = HotKeyCenter.current!
        manager.activate()
        var presses = 0
        var palette = 0
        manager.onRunCommand = { _ in presses += 1 }
        manager.onTogglePalette = { palette += 1 }
        let command = HotKeyAction.command(.sample)
        let chord = KeyShortcut.hyperChord(includesShift: includesShift)
        let hyper = KeyShortcut(
            carbonKeyCode: kVK_ANSI_G, carbonModifiers: KeyShortcut.carbonModifiers(from: chord))
        let control = KeyShortcut(carbonKeyCode: kVK_ANSI_G, carbonModifiers: controlKey)
        manager.setBinding(.combo(hyper), for: command)
        let normal = center.entries[command.defaultsKey]!
        normal.onKeyDown(0)
        normal.onKeyUp?()
        check("a normal combination dispatches", presses == 1)
        manager.setSecureInputEquivalents(includesShift: includesShift)
        let id = "secureInputEquivalent." + command.defaultsKey
        let secure = center.entries[id]!
        secure.onKeyDown(CGEventFlags.maskControl.rawValue | 1)
        secure.onKeyUp?()
        check("Left Control cannot invoke Hyper", presses == 1)
        secure.onKeyDown(CGEventFlags.maskControl.rawValue)
        secure.onKeyUp?()
        check("missing side identity cannot invoke Hyper", presses == 1)
        secure.onKeyDown(CGEventFlags.maskControl.rawValue | 0x2000)
        secure.onKeyUp?()
        check("Right Control dispatches Hyper", presses == 2)
        secure.onKeyDown(CGEventFlags.maskControl.rawValue | 0x2001)
        secure.onKeyUp?()
        check("both Controls keep the reserved Right Control route", presses == 3)
        manager.setBinding(.combo(control), for: .togglePalette)
        check(
            "shared Control combination has one registration",
            center.entries.values.filter { $0.shortcut == control }.count == 1)
        let shared = center.entries[id]!
        shared.onKeyDown(CGEventFlags.maskControl.rawValue | 1)
        shared.onKeyUp?()
        check("Left Control retains its ordinary Tachy binding", palette == 1 && presses == 3)
        shared.onKeyDown(CGEventFlags.maskControl.rawValue | 0x2000)
        shared.onKeyUp?()
        check("Right Control selects Hyper rather than ordinary binding", palette == 1 && presses == 4)
        shared.onKeyDown(CGEventFlags.maskControl.rawValue | 0x2000)
        manager.recordingAction = .togglePalette
        manager.recordingAction = nil
        let resumed = center.entries[id]!
        let beforeResume = presses
        resumed.onKeyDown(CGEventFlags.maskControl.rawValue | 1)
        resumed.onKeyUp?()
        check("recording clears the previous Hyper press route", presses == beforeResume && palette == 2)
        manager.setSecureInputEquivalents(includesShift: nil)
        check("leaving Secure Input removes equivalent", center.entries[id] == nil)
        check(
            "leaving Secure Input restores ordinary registration",
            center.entries[HotKeyAction.togglePalette.defaultsKey]?.shortcut == control)
        manager.setSecureInputEquivalents(includesShift: includesShift)
        manager.setBinding(nil, for: command)
        check("unbinding removes equivalent", center.entries[id] == nil)
        check(
            "unbinding preserves ordinary Control registration",
            center.entries[HotKeyAction.togglePalette.defaultsKey]?.shortcut == control)
        manager.setBinding(.combo(hyper), for: command)
        manager.setBinding(nil, for: .togglePalette)
        check(
            "deleting ordinary binding preserves Hyper equivalent",
            center.entries[id]?.shortcut == control
                && center.entries[HotKeyAction.togglePalette.defaultsKey] == nil)
        manager.setSecureInputEquivalents(includesShift: nil)
        manager.setBinding(.combo(control), for: command)
        manager.setBinding(.combo(hyper), for: .togglePalette)
        manager.setSecureInputEquivalents(includesShift: includesShift)
        let swappedID = "secureInputEquivalent." + HotKeyAction.togglePalette.defaultsKey
        let swapped = center.entries[swappedID]!
        let beforePress = presses
        swapped.onKeyDown(CGEventFlags.maskControl.rawValue | 1)
        swapped.onKeyUp?()
        check(
            "an ordinary Control binding still runs through a shared registration",
            presses == beforePress + 1)
        swapped.onKeyDown(CGEventFlags.maskControl.rawValue | 0x2000)
        swapped.onKeyUp?()
        check(
            "Hyper selects the other action in a shared registration",
            palette == 3 && presses == beforePress + 1)
    }

    static func allowance() {
        let domain = "tachy.hotkey-allowance-test.\(UUID())"
        let defaults = UserDefaults(suiteName: domain)!
        defer { defaults.removePersistentDomain(forName: domain) }
        let manager = HotKeyManager(defaults: defaults)
        let center = HotKeyCenter.current!
        var refused: Set<HotKeyAction> = []
        manager.allowsAction = { !refused.contains($0) }
        manager.activate()
        let actions: [HotKeyAction] = [
            .command(.sample), .systemAction(id: .sample), .quickAction(id: UUID()),
            .snippet(id: "sample")
        ]
        for (offset, action) in actions.enumerated() {
            let shortcut = KeyShortcut(carbonKeyCode: kVK_F1 + offset, carbonModifiers: cmdKey)
            manager.setBinding(.combo(shortcut), for: action)
        }
        func registered(_ action: HotKeyAction) -> Bool { center.entries[action.defaultsKey] != nil }
        check("allowed actions register", actions.allSatisfy(registered))
        refused = Set(actions)
        manager.applyAllowance()
        check("refused actions unregister", !actions.contains(where: registered))
        let late = HotKeyAction.quickAction(id: UUID())
        refused.insert(late)
        manager.setBinding(
            .combo(KeyShortcut(carbonKeyCode: kVK_ANSI_Q, carbonModifiers: cmdKey | optionKey)), for: late)
        check("binding a refused action leaves it unregistered", !registered(late))
        refused = []
        manager.applyAllowance()
        check("re-allowed actions register again", (actions + [late]).allSatisfy(registered))

        let chord = KeyShortcut.hyperChord(includesShift: false)
        let hyper = KeyShortcut(
            carbonKeyCode: kVK_ANSI_H, carbonModifiers: KeyShortcut.carbonModifiers(from: chord))
        let systemAction = HotKeyAction.systemAction(id: .sample)
        let equivalentID = "secureInputEquivalent." + systemAction.defaultsKey
        manager.setBinding(.combo(hyper), for: systemAction)
        refused = [systemAction]
        manager.applyAllowance()
        manager.setSecureInputEquivalents(includesShift: false)
        check("refused action gets no Secure Input equivalent", center.entries[equivalentID] == nil)
        refused = []
        manager.applyAllowance()
        check("re-allowed action gets its Secure Input equivalent", center.entries[equivalentID] != nil)

        let snippet = HotKeyAction.snippet(id: "sample")
        let relaunched = HotKeyManager(defaults: defaults)
        let relaunchedCenter = HotKeyCenter.current!
        var snippetsLoaded = false
        relaunched.allowsAction = { $0 != snippet || snippetsLoaded }
        relaunched.load(quickActionIDs: [])
        check("a loaded manager registers nothing", relaunchedCenter.entries.isEmpty)
        relaunched.activate()
        check("snippet waits at launch", relaunchedCenter.entries[snippet.defaultsKey] == nil)
        snippetsLoaded = true
        relaunched.applyAllowance()
        check("snippet registers once loaded", relaunchedCenter.entries[snippet.defaultsKey] != nil)
    }
    /// ⌘C, ⌘V and ⌘Q belong to every app; a global hotkey on one would take it from all of them.
    static func plainCommandCharactersNeverRegister() {
        let domain = "tachy.hotkey-plain-command-test.\(UUID())"
        let defaults = UserDefaults(suiteName: domain)!
        defer { defaults.removePersistentDomain(forName: domain) }
        let manager = HotKeyManager(defaults: defaults)
        let center = HotKeyCenter.current!
        manager.activate()
        let copy = HotKeyAction.command(.sample)
        manager.setBinding(.combo(KeyShortcut(carbonKeyCode: kVK_ANSI_C, carbonModifiers: cmdKey)), for: copy)
        check("a stored ⌘C never reaches Carbon", center.entries[copy.defaultsKey] == nil)
        manager.setBinding(
            .combo(KeyShortcut(carbonKeyCode: kVK_ANSI_C, carbonModifiers: cmdKey | optionKey)), for: copy)
        check("⌘⌥C still registers", center.entries[copy.defaultsKey] != nil)
        check("the recorder refuses ⌘V", KeyShortcut(keyCode: kVK_ANSI_V, modifierFlags: .command) == nil)
        check("the recorder still takes ⌘F5", KeyShortcut(keyCode: kVK_F5, modifierFlags: .command) != nil)
    }

    /// Settings edits bindings in another process; the main app adopts them and pauses for it.
    static func crossProcess() {
        let domain = "tachy.hotkey-cross-process-test.\(UUID())"
        let defaults = UserDefaults(suiteName: domain)!
        defer { defaults.removePersistentDomain(forName: domain) }
        let editor = HotKeyManager(defaults: defaults)
        let editorCenter = HotKeyCenter.current!
        let combo = KeyShortcut(carbonKeyCode: kVK_ANSI_K, carbonModifiers: cmdKey | optionKey)
        let action = HotKeyAction.quickAction(id: UUID())
        editor.setBinding(.combo(combo), for: action)
        check("an editing role never registers", editorCenter.entries.isEmpty)

        let mainApp = HotKeyManager(defaults: defaults)
        let center = HotKeyCenter.current!
        mainApp.activate()
        check("an untouched store adopts nothing", center.entries[action.defaultsKey] == nil)
        mainApp.reloadBindings()
        check("a binding stored elsewhere registers", center.entries[action.defaultsKey] != nil)
        let revision = mainApp.revision
        mainApp.reloadBindings()
        check("an equal reload changes nothing", mainApp.revision == revision)
        editor.setBinding(nil, for: action)
        mainApp.reloadBindings()
        check("a binding removed elsewhere unregisters", center.entries[action.defaultsKey] == nil)

        let anotherID = UUID()
        let anotherAction = HotKeyAction.quickAction(id: anotherID)
        var requestedEdit: (HotKeyAction, HotKeyBinding?)?
        editor.onBindingEdit = { requestedEdit = ($0, $1) }
        editor.setBinding(.combo(combo), for: action)
        check(
            "the editing role sends an action without writing a shared binding",
            requestedEdit?.0 == action && requestedEdit?.1 == .combo(combo)
                && defaults.object(forKey: action.defaultsKey) == nil)
        if let (action, binding) = requestedEdit { mainApp.setBinding(binding, for: action) }
        mainApp.setBinding(.doubleTap(.shift), for: anotherAction)
        editor.reloadBindings()
        editor.setBinding(nil, for: action)
        if let (action, binding) = requestedEdit { mainApp.setBinding(binding, for: action) }
        check(
            "removing one binding through its owner preserves the other item index",
            mainApp.binding(for: action) == nil && mainApp.boundQuickActionIDs == [anotherID])

        mainApp.isRecordingInSettings = true
        check("recording in Settings pauses the engines", center.isPaused)
        mainApp.isRecordingInSettings = false
        check("ending it resumes them", !center.isPaused)
    }
}
