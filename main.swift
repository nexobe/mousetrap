// MouseTrap: a high-contrast pointer finder for low vision.
// - A bright ring always follows the pointer (yellow core, black edge: visible on light and dark).
// - Optional full-screen crosshair lines that meet at the pointer (for tunnel vision).
// - Control+Option+F: "find me" pulse. A big ring shrinks onto the pointer, with lines.
// - Control+Option+C: crosshair lines on/off.
// - The pulse also plays when you move the mouse after it has been still for a while.

import Cocoa
import Carbon.HIToolbox

// MARK: - Settings

enum Prefs {
    static let d = UserDefaults.standard
    static var ringOn: Bool {
        get { d.object(forKey: "ringOn") as? Bool ?? true }
        set { d.set(newValue, forKey: "ringOn") }
    }
    static var crossOn: Bool {
        get { d.object(forKey: "crossOn") as? Bool ?? false }
        set { d.set(newValue, forKey: "crossOn") }
    }
    static var ringRadius: CGFloat {
        get { CGFloat(d.object(forKey: "ringRadius") as? Double ?? 45) }
        set { d.set(Double(newValue), forKey: "ringRadius") }
    }
    static var idlePulse: Bool {
        get { d.object(forKey: "idlePulse") as? Bool ?? true }
        set { d.set(newValue, forKey: "idlePulse") }
    }
    static var onlyWhenMoving: Bool {
        get { d.object(forKey: "onlyWhenMoving") as? Bool ?? true }
        set { d.set(newValue, forKey: "onlyWhenMoving") }
    }
    static var colorIndex: Int {
        get { d.object(forKey: "colorIndex") as? Int ?? 0 }
        set { d.set(newValue, forKey: "colorIndex") }
    }
}

let colorChoices: [(String, NSColor)] = [
    ("Yellow", NSColor(srgbRed: 1.0, green: 0.92, blue: 0.0, alpha: 1)),
    ("Magenta", NSColor(srgbRed: 1.0, green: 0.0, blue: 0.85, alpha: 1)),
    ("Cyan", NSColor(srgbRed: 0.0, green: 0.95, blue: 1.0, alpha: 1)),
    ("Lime", NSColor(srgbRed: 0.3, green: 1.0, blue: 0.0, alpha: 1)),
    ("White", NSColor.white),
]

// MARK: - Overlay (one per screen)

final class Overlay {
    let window: NSWindow
    let root = CALayer()
    let ringEdge = CAShapeLayer()
    let ringCore = CAShapeLayer()
    let crossEdge = CAShapeLayer()
    let crossCore = CAShapeLayer()
    let pulseEdge = CAShapeLayer()
    let pulseCore = CAShapeLayer()

    init(screen: NSScreen) {
        window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.setFrame(screen.frame, display: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue + 1)
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]

        let view = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
        view.wantsLayer = true
        view.layer = root
        window.contentView = view

        for l in [crossEdge, crossCore, ringEdge, ringCore, pulseEdge, pulseCore] {
            l.fillColor = nil
            l.lineCap = .round
            root.addSublayer(l)
        }
        crossEdge.lineWidth = 9
        crossCore.lineWidth = 4
        ringEdge.lineWidth = 12
        ringCore.lineWidth = 6
        pulseEdge.lineWidth = 14
        pulseCore.lineWidth = 7
        applyColor()
        window.orderFrontRegardless()
    }

    func applyColor() {
        let i = Prefs.colorIndex
        let c = colorChoices[colorChoices.indices.contains(i) ? i : 0].1.cgColor
        let edge = NSColor.black.withAlphaComponent(0.9).cgColor
        for l in [ringEdge, crossEdge, pulseEdge] { l.strokeColor = edge }
        for l in [ringCore, crossCore, pulseCore] { l.strokeColor = c }
    }

    /// p is in this window's local coordinates. pulseRadius <= 0 means no pulse.
    func update(p: CGPoint, onThisScreen: Bool, showCross: Bool, pulseRadius: CGFloat) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        let r = Prefs.ringRadius
        if onThisScreen && Prefs.ringOn {
            let ring = CGPath(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2), transform: nil)
            ringEdge.path = ring
            ringCore.path = ring
        } else {
            ringEdge.path = nil
            ringCore.path = nil
        }

        if onThisScreen && showCross {
            let b = root.bounds
            let gap = r + 8 // keep the pointer itself clear
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 0, y: p.y)); path.addLine(to: CGPoint(x: p.x - gap, y: p.y))
            path.move(to: CGPoint(x: p.x + gap, y: p.y)); path.addLine(to: CGPoint(x: b.width, y: p.y))
            path.move(to: CGPoint(x: p.x, y: 0)); path.addLine(to: CGPoint(x: p.x, y: p.y - gap))
            path.move(to: CGPoint(x: p.x, y: p.y + gap)); path.addLine(to: CGPoint(x: p.x, y: b.height))
            crossEdge.path = path
            crossCore.path = path
        } else {
            crossEdge.path = nil
            crossCore.path = nil
        }

        if onThisScreen && pulseRadius > 0 {
            let pr = pulseRadius
            let pulse = CGPath(ellipseIn: CGRect(x: p.x - pr, y: p.y - pr, width: pr * 2, height: pr * 2), transform: nil)
            pulseEdge.path = pulse
            pulseCore.path = pulse
        } else {
            pulseEdge.path = nil
            pulseCore.path = nil
        }

        CATransaction.commit()
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate {
    static var shared: AppDelegate!

    var overlays: [Overlay] = []
    var statusItem: NSStatusItem!
    var timer: Timer?
    var lastPoint = CGPoint(x: -1, y: -1)
    var lastMoveTime = Date()
    var pulseStart: Date?
    let pulseDuration: TimeInterval = 1.6 // two shrinking rings
    let idleSeconds: TimeInterval = 3
    var needsRefresh = true
    var lastButtons = 0
    var lastOpacity: Float = 1
    let holdSeconds: TimeInterval = 1.5 // ring stays this long after the mouse stops
    let fadeSeconds: TimeInterval = 0.5

    func applicationDidFinishLaunching(_ n: Notification) {
        AppDelegate.shared = self
        buildOverlays()
        buildMenu()
        registerHotKeys()
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            self?.buildOverlays()
        }
        timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer!, forMode: .common)
        pulse() // show where it is at launch
    }

    func buildOverlays() {
        overlays.forEach { $0.window.orderOut(nil) }
        overlays = NSScreen.screens.map { Overlay(screen: $0) }
        needsRefresh = true
    }

    func tick() {
        let m = NSEvent.mouseLocation
        let moved = m != lastPoint
        let now = Date()

        if moved {
            if Prefs.idlePulse, now.timeIntervalSince(lastMoveTime) > idleSeconds, pulseStart == nil {
                pulseStart = now
            }
            lastMoveTime = now
            lastPoint = m
        }

        // A click (or Magic Mouse tap-to-click) also wakes the ring. Polling needs no permission.
        let buttons = NSEvent.pressedMouseButtons
        if buttons != 0 && lastButtons == 0 {
            lastMoveTime = now
            needsRefresh = true
        }
        lastButtons = buttons

        // Fade the overlay out when the mouse is still.
        var opacity: Float = 1
        if Prefs.onlyWhenMoving && pulseStart == nil {
            let still = now.timeIntervalSince(lastMoveTime)
            if still > holdSeconds + fadeSeconds { opacity = 0 }
            else if still > holdSeconds { opacity = Float(1 - (still - holdSeconds) / fadeSeconds) }
        }
        if opacity != lastOpacity {
            for o in overlays { o.root.opacity = opacity }
            lastOpacity = opacity
        }

        var pulseRadius: CGFloat = 0
        if let s = pulseStart {
            let t = now.timeIntervalSince(s)
            if t >= pulseDuration {
                pulseStart = nil
                needsRefresh = true
            } else {
                let half = pulseDuration / 2
                let k = CGFloat((t.truncatingRemainder(dividingBy: half)) / half) // 0..1
                let eased = 1 - (1 - k) * (1 - k)
                let big: CGFloat = 420
                pulseRadius = big - (big - Prefs.ringRadius) * eased
            }
        }

        guard moved || pulseStart != nil || needsRefresh else { return }
        needsRefresh = false

        let showCross = Prefs.crossOn || pulseStart != nil
        for o in overlays {
            let f = o.window.frame
            let on = NSMouseInRect(m, f, false)
            let local = CGPoint(x: m.x - f.origin.x, y: m.y - f.origin.y)
            o.update(p: local, onThisScreen: on, showCross: showCross, pulseRadius: pulseRadius)
        }
    }

    func pulse() {
        pulseStart = Date()
    }

    // MARK: Menu

    func buildMenu() {
        if statusItem == nil {
            statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            statusItem.button?.title = "◎"
            statusItem.button?.font = NSFont.systemFont(ofSize: 18, weight: .bold)
        }
        let menu = NSMenu()

        let find = NSMenuItem(title: "Find Pointer Now   (⌃⌥F)", action: #selector(findNow), keyEquivalent: "")
        menu.addItem(find)
        menu.addItem(.separator())

        let ring = NSMenuItem(title: "Ring Around Pointer", action: #selector(toggleRing), keyEquivalent: "")
        ring.state = Prefs.ringOn ? .on : .off
        menu.addItem(ring)

        let cross = NSMenuItem(title: "Crosshair Lines   (⌃⌥C)", action: #selector(toggleCross), keyEquivalent: "")
        cross.state = Prefs.crossOn ? .on : .off
        menu.addItem(cross)

        let moving = NSMenuItem(title: "Show Only When Moving or Clicking", action: #selector(toggleMoving), keyEquivalent: "")
        moving.state = Prefs.onlyWhenMoving ? .on : .off
        menu.addItem(moving)

        let idle = NSMenuItem(title: "Pulse When I Pick Up the Mouse", action: #selector(toggleIdle), keyEquivalent: "")
        idle.state = Prefs.idlePulse ? .on : .off
        menu.addItem(idle)

        menu.addItem(.separator())

        let sizeMenu = NSMenu()
        for (name, r) in [("Medium", 30.0), ("Large", 45.0), ("Huge", 70.0), ("Giant", 100.0)] {
            let it = NSMenuItem(title: name, action: #selector(setSize(_:)), keyEquivalent: "")
            it.representedObject = r
            it.state = abs(Prefs.ringRadius - CGFloat(r)) < 0.5 ? .on : .off
            sizeMenu.addItem(it)
        }
        let sizeItem = NSMenuItem(title: "Ring Size", action: nil, keyEquivalent: "")
        sizeItem.submenu = sizeMenu
        menu.addItem(sizeItem)

        let colorMenu = NSMenu()
        for (i, c) in colorChoices.enumerated() {
            let it = NSMenuItem(title: c.0, action: #selector(setColor(_:)), keyEquivalent: "")
            it.tag = i
            it.state = i == Prefs.colorIndex ? .on : .off
            colorMenu.addItem(it)
        }
        let colorItem = NSMenuItem(title: "Color", action: nil, keyEquivalent: "")
        colorItem.submenu = colorMenu
        menu.addItem(colorItem)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit MouseTrap", action: #selector(quit), keyEquivalent: "q"))

        for item in menu.items { item.target = self }
        for item in sizeMenu.items { item.target = self }
        for item in colorMenu.items { item.target = self }
        statusItem.menu = menu
    }

    func changed() { needsRefresh = true; buildMenu() }

    @objc func findNow() { pulse() }
    @objc func toggleRing() { Prefs.ringOn.toggle(); changed() }
    @objc func toggleCross() { Prefs.crossOn.toggle(); changed() }
    @objc func toggleMoving() { Prefs.onlyWhenMoving.toggle(); lastMoveTime = Date(); changed() }
    @objc func toggleIdle() { Prefs.idlePulse.toggle(); changed() }
    @objc func setSize(_ s: NSMenuItem) { Prefs.ringRadius = CGFloat(s.representedObject as? Double ?? 45); changed() }
    @objc func setColor(_ s: NSMenuItem) {
        Prefs.colorIndex = s.tag
        overlays.forEach { $0.applyColor() }
        changed()
    }
    @objc func quit() { NSApp.terminate(nil) }

    // MARK: Global hotkeys (Carbon; needs no Accessibility permission)

    var hotKeyRefs: [EventHotKeyRef?] = []

    func registerHotKeys() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ -> OSStatus in
            var hk = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &hk)
            DispatchQueue.main.async {
                switch hk.id {
                case 1: AppDelegate.shared.findNow()
                case 2: AppDelegate.shared.toggleCross()
                default: break
                }
            }
            return noErr
        }, 1, &spec, nil, nil)

        let mods = UInt32(controlKey | optionKey)
        let sig = OSType(0x4D545250) // 'MTRP'
        for (id, key) in [(UInt32(1), kVK_ANSI_F), (UInt32(2), kVK_ANSI_C)] {
            var ref: EventHotKeyRef?
            RegisterEventHotKey(UInt32(key), mods, EventHotKeyID(signature: sig, id: id),
                                GetApplicationEventTarget(), 0, &ref)
            hotKeyRefs.append(ref)
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // menu bar only, no Dock icon
app.run()
