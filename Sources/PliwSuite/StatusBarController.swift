import AppKit
import Darwin
import SwiftUI
import PliwSuiteCore

@MainActor
final class StatusBarController: NSObject, NSPopoverDelegate {
    private let manager: ModuleManager
    private let statusItem: NSStatusItem
    private let popover: NSPopover
    private var outsideClickMonitor: Any?

    init(manager: ModuleManager) {
        self.manager = manager
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        self.popover = NSPopover()
        super.init()

        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self

        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "square.grid.2x2.fill", accessibilityDescription: "Pliw Suite")
            image?.isTemplate = true
            button.image = image
            button.toolTip = "Pliw Suite"
            button.target = self
            button.action = #selector(togglePopover)
        }
    }

    @objc func togglePopover() {
        if popover.isShown {
            closePopover()
        } else {
            showPopover()
        }
    }

    func showPopover() {
        guard let button = statusItem.button else { return }
        manager.refreshStats()

        // Lazy-build SwiftUI hosting view on open; released on close to keep idle RAM minimal.
        let view = SuitePopoverView(
            manager: manager,
            downloader: manager.downloader,
            config: manager.config,
            onClosePopover: { [weak self] in self?.closePopover() },
            onQuit: { NSApp.terminate(nil) }
        )
        let hosting = NSHostingController(rootView: view)
        hosting.sizingOptions = [.preferredContentSize]
        popover.contentViewController = hosting

        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)

        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.closePopover()
            }
        }
    }

    func closePopover() {
        popover.performClose(nil)
        removeOutsideClickMonitor()
    }

    func popoverDidClose(_ notification: Notification) {
        removeOutsideClickMonitor()
        // Free SwiftUI backing store immediately when closed and return empty malloc pages to OS
        popover.contentViewController = nil
        malloc_zone_pressure_relief(nil, 0)
    }

    private func removeOutsideClickMonitor() {
        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
    }
}
