import AppKit
import GrokUsageForecast
import WebKit

// KISS: a normal foreground window while signing in, then back to a menu bar app.
// Do not create or order an NSWindow inside attach. That runs during SwiftUI init.
final class SignInPresenter: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private weak var webView: WKWebView?
    private var container: NSView?
    private var failureBanner: NSView?
    private var failureDetailLabel: NSTextField?
    private var didPromote = false
    private var isPresenting = false
    private var isParked = false
    // Called whenever the sign-in window closes, so open OAuth popups close too.
    var onClose: (() -> Void)?
    var onRetry: (() -> Void)?

    func attach(_ webView: WKWebView) {
        self.webView = webView
    }

    func show() {
        let window = ensureWindow()
        isPresenting = true
        isParked = false
        installEditMenu()
        if NSApp.activationPolicy() != .regular {
            NSApp.setActivationPolicy(.regular)
            didPromote = true
        }
        window.ignoresMouseEvents = false
        window.alphaValue = 1
        window.setContentSize(NSSize(width: 960, height: 720))
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        if let webView {
            window.makeFirstResponder(webView)
        }
    }

    func showSignInFailure(detail: String) {
        failureDetailLabel?.stringValue = detail
        failureBanner?.isHidden = false
        show()
    }

    func hideSignInFailure() {
        failureBanner?.isHidden = true
    }

    func close() {
        onClose?()
        hideSignInFailure()
        isPresenting = false
        park()
        restorePolicy()
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        onClose?()
        hideSignInFailure()
        isPresenting = false
        park()
        restorePolicy()
        return false
    }

    /// Next main-queue turn, after SwiftUI init and layout. Also used when a background load starts.
    func schedulePark() {
        DispatchQueue.main.async { [weak self] in
            self?.park()
        }
    }

    /// Off-screen plain NSWindow with only the WKWebView.
    /// orderOut suspends hidden loads. orderBack keeps them running and does not take focus.
    /// No-op while the sign-in window is visible.
    private func park() {
        let action = SignInParking.decision(
            isPresenting: isPresenting,
            isParked: isParked,
            hasWebView: webView != nil
        )
        guard action == .parkOffscreen else { return }
        let window = ensureWindow()
        window.ignoresMouseEvents = true
        window.alphaValue = 0
        window.setFrame(NSRect(x: -3200, y: -3200, width: 960, height: 720), display: false)
        window.orderBack(nil)
        isParked = true
    }

    private func ensureWindow() -> NSWindow {
        if let window {
            return window
        }
        let window = makeWindow()
        let container = makeContainer()
        window.contentView = container
        window.initialFirstResponder = webView
        self.container = container
        self.window = window
        return window
    }

    private func makeContainer() -> NSView {
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 960, height: 720))
        if let webView {
            webView.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(webView)
        }
        let banner = makeFailureBanner()
        banner.translatesAutoresizingMaskIntoConstraints = false
        banner.isHidden = true
        container.addSubview(banner)
        failureBanner = banner
        var constraints: [NSLayoutConstraint] = [
            banner.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            banner.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            banner.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ]
        if let webView {
            constraints += [
                webView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                webView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                webView.topAnchor.constraint(equalTo: container.topAnchor),
                webView.bottomAnchor.constraint(equalTo: container.bottomAnchor)
            ]
        }
        NSLayoutConstraint.activate(constraints)
        return container
    }

    private func makeFailureBanner() -> NSView {
        let banner = NSView()
        banner.wantsLayer = true
        banner.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor

        let title = NSTextField(labelWithString: WelcomeCopy.signInFailedTitle)
        title.font = .boldSystemFont(ofSize: 13)
        let detail = NSTextField(labelWithString: WelcomeCopy.signInFailedDetail)
        detail.font = .systemFont(ofSize: 12)
        detail.textColor = .secondaryLabelColor
        failureDetailLabel = detail
        let retry = NSButton(title: WelcomeCopy.signInRetry, target: self, action: #selector(retrySignIn))
        retry.bezelStyle = .rounded
        retry.keyEquivalent = "\r"

        let text = NSStackView(views: [title, detail])
        text.orientation = .vertical
        text.alignment = .leading
        text.spacing = 2

        let row = NSStackView(views: [text, retry])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 12
        row.translatesAutoresizingMaskIntoConstraints = false
        banner.addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: banner.leadingAnchor, constant: 16),
            row.trailingAnchor.constraint(equalTo: banner.trailingAnchor, constant: -16),
            row.topAnchor.constraint(equalTo: banner.topAnchor, constant: 12),
            row.bottomAnchor.constraint(equalTo: banner.bottomAnchor, constant: -12)
        ])
        return banner
    }

    @objc private func retrySignIn() {
        hideSignInFailure()
        onRetry?()
    }

    private func restorePolicy() {
        guard didPromote else { return }
        didPromote = false
        NSApp.setActivationPolicy(.accessory)
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: -3200, y: -3200, width: 960, height: 720),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = AppBranding.displayName
        window.isReleasedWhenClosed = false
        window.delegate = self
        return window
    }

    private func installEditMenu() {
        let main = NSApp.mainMenu ?? NSMenu()
        if NSApp.mainMenu == nil {
            NSApp.mainMenu = main
        }
        if main.items.contains(where: { $0.title == "Edit" || $0.submenu?.title == "Edit" }) {
            return
        }
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        let redo = edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        edit.addItem(.separator())
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        let item = NSMenuItem(title: "Edit", action: nil, keyEquivalent: "")
        item.submenu = edit
        main.addItem(item)
    }
}
