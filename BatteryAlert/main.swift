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

func isCharging() -> Bool {
    let snapshot = IOPSCopyPowerSourcesInfo().takeRetainedValue()
    let sources = IOPSCopyPowerSourcesList(snapshot).takeRetainedValue() as [CFTypeRef]
    for source in sources {
        if let info = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any] {
            if let charging = info[kIOPSIsChargingKey] as? Bool {
                return charging
            }
        }
    }
    return false
}

// MARK: - Energy Mode

enum EnergyMode: Int {
    case automatic = 0
    case lowPower = 1
    case highPower = 2

    var title: String {
        switch self {
        case .automatic: return "Automatic"
        case .lowPower: return "Low Power"
        case .highPower: return "High Power"
        }
    }
}

func runShell(_ command: String) -> String {
    let process = Process()
    let pipe = Pipe()
    process.launchPath = "/bin/zsh"
    process.arguments = ["-c", command]
    process.standardOutput = pipe
    process.standardError = pipe
    process.launch()
    process.waitUntilExit()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
}

func getCurrentEnergyMode() -> EnergyMode {
    let output = runShell("pmset -g | grep lowpowermode")
    if output.contains("1") { return .lowPower }
    let output2 = runShell("pmset -g | grep highpowermode")
    if output2.contains("1") { return .highPower }
    return .automatic
}

func setEnergyMode(_ mode: EnergyMode) {
    switch mode {
    case .automatic:
        _ = runShell("sudo pmset -a lowpowermode 0 highpowermode 0")
    case .lowPower:
        _ = runShell("sudo pmset -a lowpowermode 1 highpowermode 0")
    case .highPower:
        _ = runShell("sudo pmset -a lowpowermode 0 highpowermode 1")
    }
}

// MARK: - Config

let defaultThreshold = 1
let defaultCheckInterval: TimeInterval = 60
let defaultCooldown: TimeInterval = 300

struct AppConfig {
    var threshold: Int
    var checkInterval: TimeInterval
    var cooldown: TimeInterval
    var alertStyle: Int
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
    var alertStyle = 0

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
                if trimmed.hasPrefix("ALERT_STYLE=") {
                    let val = trimmed.replacingOccurrences(of: "ALERT_STYLE=", with: "")
                    if let num = Int(val) { alertStyle = num }
                }
            }
        }
    }
    return AppConfig(threshold: threshold, checkInterval: checkInterval, cooldown: cooldown, alertStyle: alertStyle)
}

// MARK: - Alert Styles

enum AlertStyle: Int, CaseIterable {
    case classic = 0      // Red fullscreen
    case dark = 1         // Dark with glow
    case minimal = 2      // Small floating card
    case terminal = 3     // Matrix/hacker style

    var title: String {
        switch self {
        case .classic: return "Classic Red"
        case .dark: return "Dark"
        case .minimal: return "Minimal"
        case .terminal: return "Terminal"
        }
    }
}

var currentAlertStyle: AlertStyle = .classic

// MARK: - Alert Window

class AlertWindowController {
    var window: NSWindow?

    func showAlert(batteryLevel: Int) {
        guard window == nil else { return }

        switch currentAlertStyle {
        case .classic: showClassic(batteryLevel: batteryLevel)
        case .dark: showDark(batteryLevel: batteryLevel)
        case .minimal: showMinimal(batteryLevel: batteryLevel)
        case .terminal: showTerminal(batteryLevel: batteryLevel)
        }
    }

    func makeLabel(_ text: String, frame: NSRect, fontSize: CGFloat, color: NSColor, bold: Bool = false, mono: Bool = false) -> NSTextField {
        let label = NSTextField(frame: frame)
        label.stringValue = text
        if mono {
            label.font = NSFont.monospacedSystemFont(ofSize: fontSize, weight: bold ? .bold : .regular)
        } else {
            label.font = bold ? NSFont.boldSystemFont(ofSize: fontSize) : NSFont.systemFont(ofSize: fontSize)
        }
        label.alignment = .center
        label.isBezeled = false
        label.drawsBackground = false
        label.isEditable = false
        label.isSelectable = false
        label.textColor = color
        return label
    }

    func makeFullscreenWindow() -> (NSWindow, NSRect) {
        let screen = NSScreen.main ?? NSScreen.screens[0]
        let frame = screen.frame
        let win = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        win.level = .screenSaver
        win.isOpaque = false
        win.hasShadow = false
        win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        return (win, frame)
    }

    // --- Classic Red ---
    func showClassic(batteryLevel: Int) {
        let (win, frame) = makeFullscreenWindow()
        win.backgroundColor = NSColor(red: 0.8, green: 0.0, blue: 0.0, alpha: 0.95)
        let v = NSView(frame: frame)

        v.addSubview(makeLabel("\u{26A0}\u{FE0F}", frame: NSRect(x: 0, y: frame.height * 0.55, width: frame.width, height: frame.height * 0.25), fontSize: 150, color: .white))
        v.addSubview(makeLabel("LOW BATTERY!", frame: NSRect(x: 40, y: frame.height * 0.40, width: frame.width - 80, height: frame.height * 0.18), fontSize: 96, color: .white, bold: true))
        v.addSubview(makeLabel("Battery: \(batteryLevel)%", frame: NSRect(x: 40, y: frame.height * 0.30, width: frame.width - 80, height: frame.height * 0.10), fontSize: 64, color: NSColor(white: 1.0, alpha: 0.9)))
        v.addSubview(makeLabel("PLUG IN THE CHARGER NOW!", frame: NSRect(x: 40, y: frame.height * 0.18, width: frame.width - 80, height: frame.height * 0.10), fontSize: 48, color: .yellow, bold: true))
        v.addSubview(makeLabel("Press any key or click to dismiss", frame: NSRect(x: 40, y: frame.height * 0.08, width: frame.width - 80, height: frame.height * 0.06), fontSize: 24, color: NSColor(white: 1.0, alpha: 0.6)))

        win.contentView = v
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.window = win
    }

    // --- Dark with glow ---
    func showDark(batteryLevel: Int) {
        let (win, frame) = makeFullscreenWindow()
        win.backgroundColor = NSColor(white: 0.05, alpha: 0.95)
        let v = NSView(frame: frame)

        v.addSubview(makeLabel("\u{1F50B}", frame: NSRect(x: 0, y: frame.height * 0.55, width: frame.width, height: frame.height * 0.25), fontSize: 120, color: .white))
        v.addSubview(makeLabel("Low Battery", frame: NSRect(x: 40, y: frame.height * 0.42, width: frame.width - 80, height: frame.height * 0.14), fontSize: 80, color: NSColor.systemRed, bold: true))
        v.addSubview(makeLabel("\(batteryLevel)%", frame: NSRect(x: 40, y: frame.height * 0.30, width: frame.width - 80, height: frame.height * 0.12), fontSize: 120, color: NSColor(red: 1.0, green: 0.3, blue: 0.2, alpha: 1.0), bold: true))
        v.addSubview(makeLabel("Connect your charger", frame: NSRect(x: 40, y: frame.height * 0.20, width: frame.width - 80, height: frame.height * 0.08), fontSize: 36, color: NSColor(white: 0.7, alpha: 1.0)))
        v.addSubview(makeLabel("Press any key or click to dismiss", frame: NSRect(x: 40, y: frame.height * 0.08, width: frame.width - 80, height: frame.height * 0.06), fontSize: 20, color: NSColor(white: 0.4, alpha: 1.0)))

        win.contentView = v
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.window = win
    }

    // --- Minimal floating card ---
    func showMinimal(batteryLevel: Int) {
        let screen = NSScreen.main ?? NSScreen.screens[0]
        let cardW: CGFloat = 400
        let cardH: CGFloat = 200
        let x = (screen.frame.width - cardW) / 2
        let y = screen.frame.height - cardH - 80

        let win = NSWindow(contentRect: NSRect(x: x, y: y, width: cardW, height: cardH), styleMask: [.borderless], backing: .buffered, defer: false)
        win.level = .floating
        win.isOpaque = false
        win.hasShadow = true
        win.backgroundColor = .clear
        win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let v = NSView(frame: NSRect(x: 0, y: 0, width: cardW, height: cardH))
        v.wantsLayer = true
        v.layer?.backgroundColor = NSColor(white: 0.15, alpha: 0.95).cgColor
        v.layer?.cornerRadius = 20

        v.addSubview(makeLabel("\u{26A0}\u{FE0F} \(batteryLevel)%", frame: NSRect(x: 20, y: 110, width: cardW - 40, height: 60), fontSize: 48, color: .white, bold: true))
        v.addSubview(makeLabel("Battery is low. Plug in your charger.", frame: NSRect(x: 20, y: 60, width: cardW - 40, height: 40), fontSize: 18, color: NSColor(white: 0.8, alpha: 1.0)))
        v.addSubview(makeLabel("Click to dismiss", frame: NSRect(x: 20, y: 20, width: cardW - 40, height: 30), fontSize: 14, color: NSColor(white: 0.5, alpha: 1.0)))

        win.contentView = v
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.window = win
    }

    // --- Terminal / hacker style ---
    func showTerminal(batteryLevel: Int) {
        let (win, frame) = makeFullscreenWindow()
        win.backgroundColor = NSColor(white: 0.0, alpha: 0.95)
        let v = NSView(frame: frame)

        let green = NSColor(red: 0.0, green: 1.0, blue: 0.0, alpha: 1.0)
        let dimGreen = NSColor(red: 0.0, green: 0.7, blue: 0.0, alpha: 0.7)

        v.addSubview(makeLabel("$ battery --status", frame: NSRect(x: 40, y: frame.height * 0.60, width: frame.width - 80, height: frame.height * 0.08), fontSize: 36, color: dimGreen, mono: true))
        v.addSubview(makeLabel("CRITICAL: Battery at \(batteryLevel)%", frame: NSRect(x: 40, y: frame.height * 0.50, width: frame.width - 80, height: frame.height * 0.08), fontSize: 48, color: NSColor.systemRed, bold: true, mono: true))
        v.addSubview(makeLabel("[ERROR] Power source depleted", frame: NSRect(x: 40, y: frame.height * 0.42, width: frame.width - 80, height: frame.height * 0.06), fontSize: 28, color: NSColor(red: 1.0, green: 0.3, blue: 0.3, alpha: 1.0), mono: true))
        v.addSubview(makeLabel("$ sudo plug-in --charger --now", frame: NSRect(x: 40, y: frame.height * 0.32, width: frame.width - 80, height: frame.height * 0.06), fontSize: 32, color: green, mono: true))
        v.addSubview(makeLabel("// press any key to continue_", frame: NSRect(x: 40, y: frame.height * 0.08, width: frame.width - 80, height: frame.height * 0.06), fontSize: 20, color: dimGreen, mono: true))

        win.contentView = v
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

func makeMenuBarIcon(batteryLevel: Int? = nil, charging: Bool = false, lowPowerMode: Bool = false) -> NSImage {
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
            if lowPowerMode {
                NSColor.systemYellow.setFill()
            } else if level <= 10 {
                NSColor.systemRed.setFill()
            } else if level <= 25 {
                NSColor.systemOrange.setFill()
            } else {
                NSColor.systemGreen.setFill()
            }
            fillPath.fill()
        }

        // Charging bolt
        if charging {
            let bolt = NSBezierPath()
            bolt.move(to: NSPoint(x: 10.5, y: 13))
            bolt.line(to: NSPoint(x: 7.5, y: 8.5))
            bolt.line(to: NSPoint(x: 9.5, y: 8.5))
            bolt.line(to: NSPoint(x: 8.5, y: 3))
            bolt.line(to: NSPoint(x: 11.5, y: 7.5))
            bolt.line(to: NSPoint(x: 9.5, y: 7.5))
            bolt.close()
            NSColor.white.setFill()
            bolt.fill()
        }

        // Exclamation mark for low battery (only when not charging)
        if !charging, let level = batteryLevel, level <= 10 {
            let exX: CGFloat = 9.5
            let linePath = NSBezierPath()
            linePath.move(to: NSPoint(x: exX, y: 12))
            linePath.line(to: NSPoint(x: exX, y: 7.5))
            linePath.lineWidth = 1.8
            linePath.lineCapStyle = .round
            NSColor.white.setStroke()
            linePath.stroke()
            let dotRect = NSRect(x: exX - 0.9, y: 4.5, width: 1.8, height: 1.8)
            NSColor.white.setFill()
            NSBezierPath(ovalIn: dotRect).fill()
        }

        return true
    }
    let isColored = lowPowerMode || charging || (batteryLevel != nil && batteryLevel! <= 10)
    image.isTemplate = !isColored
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
    var energyModeItems: [NSMenuItem] = []
    var alertStyleMenu: NSMenu!
    var batteryTitleItem: NSMenuItem!
    var powerSourceItem: NSMenuItem!
    var currentEnergyMode: EnergyMode = .automatic

    func applicationDidFinishLaunching(_ notification: Notification) {
        let config = loadConfig()
        threshold = config.threshold
        checkInterval = config.checkInterval
        cooldown = config.cooldown
        currentAlertStyle = AlertStyle(rawValue: config.alertStyle) ?? .classic
        currentEnergyMode = getCurrentEnergyMode()

        // Menu bar icon
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = makeMenuBarIcon()
        }

        let menu = NSMenu()
        menu.delegate = self

        // Battery header with level
        batteryTitleItem = NSMenuItem(title: "Battery", action: nil, keyEquivalent: "")
        menu.addItem(batteryTitleItem)

        // Power source
        powerSourceItem = NSMenuItem(title: "Power Source: Battery", action: nil, keyEquivalent: "")
        powerSourceItem.isEnabled = false
        menu.addItem(powerSourceItem)

        menu.addItem(NSMenuItem.separator())

        // Energy Mode section
        let energyHeader = NSMenuItem(title: "Energy Mode", action: nil, keyEquivalent: "")
        energyHeader.isEnabled = false
        menu.addItem(energyHeader)

        for mode in [EnergyMode.automatic, .lowPower, .highPower] {
            let item = NSMenuItem(title: mode.title, action: #selector(setEnergyModeAction(_:)), keyEquivalent: "")
            item.tag = mode.rawValue
            item.state = mode == currentEnergyMode ? .on : .off
            energyModeItems.append(item)
            menu.addItem(item)
        }

        menu.addItem(NSMenuItem.separator())

        // Alert settings
        let thresholdItem = NSMenuItem(title: "Alert Threshold: \(threshold)%", action: nil, keyEquivalent: "")
        thresholdMenu = NSMenu()
        for value in [1, 3, 5, 10, 15, 20, 25, 30, 40, 50] {
            let item = NSMenuItem(title: "\(value)%", action: #selector(setThreshold(_:)), keyEquivalent: "")
            item.tag = value
            if value == threshold { item.state = .on }
            thresholdMenu.addItem(item)
        }
        thresholdItem.submenu = thresholdMenu
        menu.addItem(thresholdItem)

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

        // Alert style submenu
        let styleItem = NSMenuItem(title: "Alert Style: \(currentAlertStyle.title)", action: nil, keyEquivalent: "")
        alertStyleMenu = NSMenu()
        for style in AlertStyle.allCases {
            let item = NSMenuItem(title: style.title, action: #selector(setAlertStyle(_:)), keyEquivalent: "")
            item.tag = style.rawValue
            if style == currentAlertStyle { item.state = .on }
            alertStyleMenu.addItem(item)
        }
        styleItem.submenu = alertStyleMenu
        menu.addItem(styleItem)

        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Test Alert", action: #selector(testAlert), keyEquivalent: "t"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Battery Settings...", action: #selector(openBatterySettings), keyEquivalent: ""))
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
        guard let level = getBatteryLevel() else { return }

        let onBattery = isOnBattery()
        let charging = isCharging()
        let lowPower = currentEnergyMode == .lowPower

        if let button = statusItem.button {
            button.image = makeMenuBarIcon(batteryLevel: level, charging: charging, lowPowerMode: lowPower)
            button.title = " \(level)%"
        }

        // Update menu items
        batteryTitleItem.title = "Battery \(level)%"
        powerSourceItem.title = charging ? "Power Source: Power Adapter" : "Power Source: Battery"

        // Only alert when on battery
        if onBattery && level <= threshold {
            let now = Date()
            if now.timeIntervalSince(lastAlertTime) >= cooldown {
                lastAlertTime = now
                alertController.showAlert(batteryLevel: level)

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
        ALERT_STYLE=\(currentAlertStyle.rawValue)
        """
        try? config.write(toFile: configDir + "/config.sh", atomically: true, encoding: .utf8)
    }

    @objc func setAlertStyle(_ sender: NSMenuItem) {
        guard let style = AlertStyle(rawValue: sender.tag) else { return }
        currentAlertStyle = style
        for item in alertStyleMenu.items {
            item.state = item.tag == style.rawValue ? .on : .off
        }
        if let parent = statusItem.menu?.items.first(where: { $0.submenu == alertStyleMenu }) {
            parent.title = "Alert Style: \(style.title)"
        }
        saveConfig()
    }

    @objc func setEnergyModeAction(_ sender: NSMenuItem) {
        guard let mode = EnergyMode(rawValue: sender.tag) else { return }
        currentEnergyMode = mode
        for item in energyModeItems {
            item.state = item.tag == mode.rawValue ? .on : .off
        }
        DispatchQueue.global(qos: .userInitiated).async {
            setEnergyMode(mode)
            DispatchQueue.main.async { [weak self] in
                self?.checkBattery()
            }
        }
    }

    @objc func openBatterySettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.battery")!)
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

extension AppDelegate: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        // Refresh state every time menu opens
        currentEnergyMode = getCurrentEnergyMode()
        for item in energyModeItems {
            item.state = item.tag == currentEnergyMode.rawValue ? .on : .off
        }
        checkBattery()
    }
}

// MARK: - Main

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
