import Cocoa
import IOKit.ps

// MARK: - Battery Helper

func getBatteryLevel() -> Int? {
    let snapshot = IOPSCopyPowerSourcesInfo().takeRetainedValue()
    let sources = IOPSCopyPowerSourcesList(snapshot).takeRetainedValue() as [CFTypeRef]
    for source in sources {
        if let info = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any] {
            if let capacity = info[kIOPSCurrentCapacityKey] as? Int {
                return capacity
            }
        }
    }
    return nil
}

func isOnBattery() -> Bool {
    let snapshot = IOPSCopyPowerSourcesInfo().takeRetainedValue()
    let sources = IOPSCopyPowerSourcesList(snapshot).takeRetainedValue() as [CFTypeRef]
    for source in sources {
        if let info = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any] {
            if let powerSource = info[kIOPSPowerSourceStateKey] as? String {
                return powerSource == kIOPSBatteryPowerValue
            }
        }
    }
    return false
}

// MARK: - Config

let defaultThreshold = 1
let defaultCheckInterval: TimeInterval = 60
let defaultCooldown: TimeInterval = 300

struct AppConfig {
    var threshold: Int
    var checkInterval: TimeInterval
    var cooldown: TimeInterval
}

func configPaths() -> [String] {
    return [
        Bundle.main.bundlePath + "/../config.sh",
        NSHomeDirectory() + "/.config/low-battery-alert/config.sh"
    ]
}

func loadConfig() -> AppConfig {
    var threshold = defaultThreshold
    var checkInterval = defaultCheckInterval
    var cooldown = defaultCooldown

    for path in configPaths() {
        if let content = try? String(contentsOfFile: path, encoding: .utf8) {
            for line in content.components(separatedBy: "\n") {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed.hasPrefix("BATTERY_THRESHOLD=") {
                    let val = trimmed.replacingOccurrences(of: "BATTERY_THRESHOLD=", with: "")
                    if let num = Int(val) { threshold = num }
                }
                if trimmed.hasPrefix("CHECK_INTERVAL=") {
                    let val = trimmed.replacingOccurrences(of: "CHECK_INTERVAL=", with: "")
                    if let num = Double(val) { checkInterval = num }
                }
                if trimmed.hasPrefix("COOLDOWN=") {
                    let val = trimmed.replacingOccurrences(of: "COOLDOWN=", with: "")
                    if let num = Double(val) { cooldown = num }
                }
            }
        }
    }
    return AppConfig(threshold: threshold, checkInterval: checkInterval, cooldown: cooldown)
}

// MARK: - Alert Window

class AlertWindowController {
    var window: NSWindow?

    func showAlert(batteryLevel: Int) {
        guard window == nil else { return }

        let screen = NSScreen.main ?? NSScreen.screens[0]
        let frame = screen.frame

        let win = NSWindow(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        win.level = .screenSaver
        win.backgroundColor = NSColor(red: 0.8, green: 0.0, blue: 0.0, alpha: 0.95)
        win.isOpaque = false
        win.hasShadow = false
        win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let contentView = NSView(frame: frame)

        func makeLabel(_ text: String, y: CGFloat, height: CGFloat, fontSize: CGFloat, color: NSColor, bold: Bool = false) -> NSTextField {
            let label = NSTextField(frame: NSRect(x: 40, y: frame.height * y, width: frame.width - 80, height: frame.height * height))
            label.stringValue = text
            label.font = bold ? NSFont.boldSystemFont(ofSize: fontSize) : NSFont.systemFont(ofSize: fontSize)
            label.alignment = .center
            label.isBezeled = false
            label.drawsBackground = false
            label.isEditable = false
            label.isSelectable = false
            label.textColor = color
            return label
        }

        // Warning icon
        let icon = makeLabel("\u{26A0}\u{FE0F}", y: 0.55, height: 0.25, fontSize: 150, color: .white)
        icon.frame = NSRect(x: 0, y: frame.height * 0.55, width: frame.width, height: frame.height * 0.25)
        contentView.addSubview(icon)

        contentView.addSubview(makeLabel("LOW BATTERY!", y: 0.40, height: 0.18, fontSize: 96, color: .white, bold: true))
        contentView.addSubview(makeLabel("Battery: \(batteryLevel)%", y: 0.30, height: 0.10, fontSize: 64, color: NSColor(white: 1.0, alpha: 0.9)))
        contentView.addSubview(makeLabel("PLUG IN THE CHARGER NOW!", y: 0.18, height: 0.10, fontSize: 48, color: .yellow, bold: true))
        contentView.addSubview(makeLabel("Press any key or click to dismiss", y: 0.08, height: 0.06, fontSize: 24, color: NSColor(white: 1.0, alpha: 0.6)))

        win.contentView = contentView
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        self.window = win
    }

    func dismiss() {
        window?.orderOut(nil)
        window = nil
    }
}

// MARK: - Custom Icon

func makeMenuBarIcon(batteryLevel: Int? = nil) -> NSImage {
    let size = NSSize(width: 22, height: 16)
    let image = NSImage(size: size, flipped: false) { rect in
        NSGraphicsContext.current?.cgContext.setLineWidth(1.2)

        // Battery body
        let bodyRect = NSRect(x: 1, y: 3, width: 16, height: 10)
        let bodyPath = NSBezierPath(roundedRect: bodyRect, xRadius: 2, yRadius: 2)
        NSColor.labelColor.setStroke()
        bodyPath.lineWidth = 1.2
        bodyPath.stroke()

        // Battery terminal
        let termRect = NSRect(x: 17, y: 5.5, width: 2.5, height: 5)
        let termPath = NSBezierPath(roundedRect: termRect, xRadius: 0.8, yRadius: 0.8)
        NSColor.labelColor.setFill()
        termPath.fill()

        // Charge level bar
        if let level = batteryLevel {
            let maxFillWidth: CGFloat = 12.5
            let fillWidth = max(1.5, maxFillWidth * CGFloat(level) / 100.0)
            let fillRect = NSRect(x: 2.8, y: 4.8, width: fillWidth, height: 6.4)
            let fillPath = NSBezierPath(roundedRect: fillRect, xRadius: 1.2, yRadius: 1.2)
            if level <= 10 {
                NSColor.systemRed.setFill()
            } else if level <= 25 {
                NSColor.systemOrange.setFill()
            } else {
                NSColor.systemGreen.setFill()
            }
            fillPath.fill()
        }

        // Exclamation mark for low battery
        if let level = batteryLevel, level <= 10 {
            let exX: CGFloat = 9.5
            // Exclamation line
            let linePath = NSBezierPath()
            linePath.move(to: NSPoint(x: exX, y: 12))
            linePath.line(to: NSPoint(x: exX, y: 7.5))
            linePath.lineWidth = 1.8
            linePath.lineCapStyle = .round
            NSColor.white.setStroke()
            linePath.stroke()
            // Exclamation dot
            let dotRect = NSRect(x: exX - 0.9, y: 4.5, width: 1.8, height: 1.8)
            NSColor.white.setFill()
            NSBezierPath(ovalIn: dotRect).fill()
        }

        return true
    }
    image.isTemplate = (batteryLevel == nil || batteryLevel! > 10)
    return image
}

// MARK: - App Delegate

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var alertController = AlertWindowController()
    var timer: Timer?
    var lastAlertTime: Date = .distantPast
    var threshold: Int = 1
    var checkInterval: TimeInterval = 60
    var cooldown: TimeInterval = 300
    var thresholdMenu: NSMenu!
    var intervalMenu: NSMenu!

    func applicationDidFinishLaunching(_ notification: Notification) {
        let config = loadConfig()
        threshold = config.threshold
        checkInterval = config.checkInterval
        cooldown = config.cooldown

        // Menu bar icon
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = makeMenuBarIcon()
        }

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Low Battery Alert", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())

        // Threshold submenu
        let thresholdItem = NSMenuItem(title: "Threshold: \(threshold)%", action: nil, keyEquivalent: "")
        thresholdMenu = NSMenu()
        for value in [1, 3, 5, 10, 15, 20, 25, 30, 40, 50] {
            let item = NSMenuItem(title: "\(value)%", action: #selector(setThreshold(_:)), keyEquivalent: "")
            item.tag = value
            if value == threshold { item.state = .on }
            thresholdMenu.addItem(item)
        }
        thresholdItem.submenu = thresholdMenu
        menu.addItem(thresholdItem)

        // Check interval submenu
        let intervalItem = NSMenuItem(title: "Check every: \(formatInterval(checkInterval))", action: nil, keyEquivalent: "")
        intervalMenu = NSMenu()
        for seconds in [10, 30, 60, 120, 300, 600] {
            let item = NSMenuItem(title: formatInterval(TimeInterval(seconds)), action: #selector(setInterval(_:)), keyEquivalent: "")
            item.tag = seconds
            if seconds == Int(checkInterval) { item.state = .on }
            intervalMenu.addItem(item)
        }
        intervalItem.submenu = intervalMenu
        menu.addItem(intervalItem)

        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Test Alert", action: #selector(testAlert), keyEquivalent: "t"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q"))
        statusItem.menu = menu

        // Dismiss on click
        NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            if self?.alertController.window != nil {
                self?.alertController.dismiss()
                return nil
            }
            return event
        }

        // Dismiss on any key
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if self?.alertController.window != nil {
                self?.alertController.dismiss()
                return nil
            }
            return event
        }

        // Start monitoring
        startTimer()
        checkBattery()
    }

    func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: checkInterval, repeats: true) { [weak self] _ in
            self?.checkBattery()
        }
    }

    func formatInterval(_ seconds: TimeInterval) -> String {
        let s = Int(seconds)
        if s < 60 { return "\(s)s" }
        let m = s / 60
        if s % 60 == 0 { return "\(m)m" }
        return "\(m)m \(s % 60)s"
    }

    func checkBattery() {
        guard isOnBattery(), let level = getBatteryLevel() else { return }

        if let button = statusItem.button {
            button.image = makeMenuBarIcon(batteryLevel: level)
            button.title = " \(level)%"
        }

        if level <= threshold {
            let now = Date()
            if now.timeIntervalSince(lastAlertTime) >= cooldown {
                lastAlertTime = now
                alertController.showAlert(batteryLevel: level)

                // Auto-dismiss after 60 seconds
                DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in
                    self?.alertController.dismiss()
                }
            }
        }
    }

    @objc func setThreshold(_ sender: NSMenuItem) {
        threshold = sender.tag
        lastAlertTime = .distantPast

        // Update menu checkmarks and parent title
        for item in thresholdMenu.items {
            item.state = item.tag == threshold ? .on : .off
        }
        if let parent = statusItem.menu?.items.first(where: { $0.submenu == thresholdMenu }) {
            parent.title = "Threshold: \(threshold)%"
        }

        saveConfig()
    }

    @objc func setInterval(_ sender: NSMenuItem) {
        checkInterval = TimeInterval(sender.tag)

        // Update menu checkmarks and parent title
        for item in intervalMenu.items {
            item.state = item.tag == sender.tag ? .on : .off
        }
        if let parent = statusItem.menu?.items.first(where: { $0.submenu == intervalMenu }) {
            parent.title = "Check every: \(formatInterval(checkInterval))"
        }

        // Restart timer with new interval
        startTimer()
        saveConfig()
    }

    func saveConfig() {
        let configDir = NSHomeDirectory() + "/.config/low-battery-alert"
        try? FileManager.default.createDirectory(atPath: configDir, withIntermediateDirectories: true)
        let config = """
        # Low Battery Alert Configuration
        BATTERY_THRESHOLD=\(threshold)
        CHECK_INTERVAL=\(Int(checkInterval))
        COOLDOWN=\(Int(cooldown))
        """
        try? config.write(toFile: configDir + "/config.sh", atomically: true, encoding: .utf8)
    }

    @objc func testAlert() {
        let level = getBatteryLevel() ?? 0
        alertController.showAlert(batteryLevel: level)
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in
            self?.alertController.dismiss()
        }
    }

    @objc func quit() {
        NSApplication.shared.terminate(nil)
    }
}

// MARK: - Main

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
