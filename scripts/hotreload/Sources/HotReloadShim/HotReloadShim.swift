import Foundation
import InjectionLite
import UIKit

/// Glue between InjectionLite and the host machine. InjectionLite does the compiling and loading; this reports each
/// step as one JSON line in a file the host can read, refreshes the screen after a reload and shows a status pill.
///
/// Everything here runs inside the simulated app, but only because the dylib was inserted at launch; the app does not
/// link it. Events are written from `DispatchQueue.main.async` blocks so they stay in order with InjectionLite, which
/// does its work on the main queue in the simulator.
@MainActor
@objc(HotReloadShim)
public final class HotReloadShim: NSObject {
    static let reloadFinished = Notification.Name("HotReloadDidFinish")
    static let injectionNotification = Notification.Name("INJECTION_BUNDLE_NOTIFICATION")

    private static let shared = HotReloadShim()

    private let events = EventLog(path: ProcessInfo.processInfo.environment["HOTRELOAD_EVENTS_FILE"])
    private let pill = StatusPill()
    private var currentFile = ""
    /// Set the instant compilation starts, from InjectionLite's own thread, so timings aren't skewed by queueing.
    nonisolated(unsafe) private static var compileStarted = Date()
    private var lastCompileMilliseconds = 0

    /// Called from `+load` on the main thread as the dylib loads.
    @objc public nonisolated class func start() {
        MainActor.assumeIsolated { shared.begin() }
    }

    private func begin() {
        StdoutTap.install(
            onWatching: { [events] directories in
                DispatchQueue.main.async {
                    events.write(["event": "watching", "directories": directories, "root": ProcessInfo.processInfo.environment["HOTRELOAD_ROOT"] ?? ""])
                }
            },
            onWarning: { [events] message in
                DispatchQueue.main.async { events.write(["event": "warning", "message": message]) }
            }
        )

        Recompiler.onCompilationEvent = { [weak self] file, status, detail in
            // Read the captured errors now, on the thread InjectionLite ran on, before anything else can clear them.
            let stamp = Date()
            let errors = status == "failed" ? StdoutTap.takeErrors() : []
            if status == "compiling" {
                StdoutTap.resetErrors()
                Self.compileStarted = stamp
            }
            DispatchQueue.main.async { self?.compilation(file: file, status: status, detail: detail, errors: errors, at: stamp) }
        }

        NotificationCenter.default.addObserver(forName: Self.injectionNotification, object: nil, queue: nil) { [weak self] _ in
            let stamp = Date()
            DispatchQueue.main.async { self?.reloaded(at: stamp) }
        }
    }

    private func compilation(file: String, status: String, detail: String?, errors: [CompileError], at stamp: Date) {
        switch status {
        case "compiling":
            currentFile = file
            events.write(["event": "compiling", "file": file], at: stamp)
        case "compiled":
            lastCompileMilliseconds = Int(detail?.replacingOccurrences(of: "ms", with: "") ?? "") ?? 0
            events.write(["event": "compiled", "file": file, "ms": lastCompileMilliseconds], at: stamp)
        case "failed":
            events.write([
                "event": "failed",
                "file": file,
                "errors": errors.map { ["file": $0.file, "line": $0.line, "column": $0.column, "message": $0.message] },
            ], at: stamp)
            let first = errors.first
            let location = first.map { "\(URL(fileURLWithPath: $0.file).lastPathComponent):\($0.line)" } ?? file
            pill.show("✖︎ \(max(errors.count, 1)) error\(errors.count == 1 ? "" : "s") · \(location)", isError: true)
        default:
            break
        }
    }

    private func reloaded(at stamp: Date) {
        let milliseconds = Int(stamp.timeIntervalSince(Self.compileStarted) * 1000)
        UIRefresh.refreshEverything(excluding: pill.window)
        // SwiftUI redraws only what changed, so apps listen for this to rebuild their view trees.
        NotificationCenter.default.post(name: Self.reloadFinished, object: nil)
        events.write(["event": "reloaded", "file": currentFile, "ms": milliseconds, "compileMs": lastCompileMilliseconds], at: stamp)
        pill.show("⚡︎ \(currentFile) · \(milliseconds) ms", isError: false)
    }
}

// MARK: - Event log

/// Appends one JSON object per line to a file on the host (simulated apps can write anywhere the host user can).
final class EventLog {
    private let path: String?

    init(path: String?) {
        self.path = path
    }

    func write(_ fields: [String: Any], at date: Date = Date()) {
        guard let path else { return }
        var line = fields
        line["ts"] = (date.timeIntervalSince1970 * 1000).rounded() / 1000
        line["pid"] = Int(ProcessInfo.processInfo.processIdentifier)
        guard var data = try? JSONSerialization.data(withJSONObject: line, options: [.sortedKeys]) else { return }
        data.append(0x0A)
        let descriptor = open(path, O_WRONLY | O_APPEND | O_CREAT, 0o644)
        guard descriptor >= 0 else { return }
        // One write call per line, so lines from different processes never interleave.
        _ = data.withUnsafeBytes { Darwin.write(descriptor, $0.baseAddress, data.count) }
        close(descriptor)
    }
}

// MARK: - Reading InjectionLite's output

struct CompileError {
    let file: String
    let line: Int
    let column: Int
    let message: String
}

/// InjectionLite reports through `print`, so to learn what it said, stdout is replaced with a stream that forwards
/// every byte to the real stdout and also looks at each line. It is synchronous, which keeps ordering exact.
enum StdoutTap {
    nonisolated(unsafe) private static var originalDescriptor: Int32 = -1
    nonisolated(unsafe) private static var pending = Data()
    nonisolated(unsafe) private static var errors: [CompileError] = []
    nonisolated(unsafe) private static var onWatching: (([String]) -> Void)?
    nonisolated(unsafe) private static var onWarning: ((String) -> Void)?
    private static let lock = NSLock()
    private static let errorPattern = try! NSRegularExpression(pattern: #"^(/.+?\.swift):(\d+):(\d+): error: (.*)$"#)

    static func install(onWatching: @escaping ([String]) -> Void, onWarning: @escaping (String) -> Void) {
        self.onWatching = onWatching
        self.onWarning = onWarning
        originalDescriptor = dup(1)
        guard originalDescriptor >= 0 else { return }
        let stream = funopen(nil, nil, { _, buffer, count in
            guard let buffer else { return count }
            StdoutTap.receive(UnsafeRawBufferPointer(start: buffer, count: Int(count)))
            return count
        }, nil, nil)
        guard let stream else { return }
        setvbuf(stream, nil, _IOLBF, 0)
        stdout = stream
    }

    static func takeErrors() -> [CompileError] {
        lock.lock()
        defer { lock.unlock() }
        return errors
    }

    static func resetErrors() {
        lock.lock()
        errors = []
        lock.unlock()
    }

    private static func receive(_ bytes: UnsafeRawBufferPointer) {
        _ = Darwin.write(originalDescriptor, bytes.baseAddress, bytes.count)
        lock.lock()
        pending.append(contentsOf: bytes)
        var lines: [String] = []
        while let newline = pending.firstIndex(of: 0x0A) {
            lines.append(String(decoding: pending[pending.startIndex..<newline], as: UTF8.self))
            pending.removeSubrange(pending.startIndex...newline)
        }
        lock.unlock()
        lines.forEach(inspect)
    }

    private static func inspect(_ line: String) {
        let range = NSRange(line.startIndex..., in: line)
        if let match = errorPattern.firstMatch(in: line, range: range), match.numberOfRanges == 5 {
            func text(_ index: Int) -> String { Range(match.range(at: index), in: line).map { String(line[$0]) } ?? "" }
            let error = CompileError(file: text(1), line: Int(text(2)) ?? 0, column: Int(text(3)) ?? 0, message: text(4))
            lock.lock()
            errors.append(error)
            lock.unlock()
        } else if let marker = line.range(of: "Watching for source changes under ") {
            let directories = line[marker.upperBound...].components(separatedBy: ", ").map { $0.replacingOccurrences(of: "/...", with: "") }
            onWatching?(directories)
        } else if line.contains("⚠️") {
            onWarning?(line.trimmingCharacters(in: .whitespaces))
        }
    }
}

// MARK: - Screen refresh

enum UIRefresh {
    /// Marks every view in every visible window as needing layout and drawing, so UIKit code picks up the new code.
    @MainActor
    static func refreshEverything(excluding ignored: UIWindow?) {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows where window !== ignored && !window.isHidden {
                if let root = window.rootViewController { refresh(root) }
                invalidate(window)
                window.layoutIfNeeded()
            }
        }
    }

    @MainActor
    private static func refresh(_ controller: UIViewController) {
        controller.viewIfLoaded?.setNeedsLayout()
        controller.view.setNeedsUpdateConstraints()
        controller.children.forEach(refresh)
        if let presented = controller.presentedViewController { refresh(presented) }
    }

    @MainActor
    private static func invalidate(_ view: UIView) {
        view.setNeedsLayout()
        view.setNeedsDisplay()
        view.subviews.forEach(invalidate)
    }
}

// MARK: - Status pill

/// A small, untouchable capsule at the top of the screen saying what the last reload did.
@MainActor
final class StatusPill {
    private(set) var window: UIWindow?
    private let label = UILabel()
    private var hideTask: DispatchWorkItem?

    func show(_ text: String, isError: Bool) {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first(where: { $0.activationState == .foregroundActive })
            ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
        let window = self.window ?? makeWindow(in: scene)
        self.window = window
        label.text = "  \(text)  "
        label.backgroundColor = isError ? UIColor.systemRed : UIColor.systemGreen.withAlphaComponent(0.92)
        window.isHidden = false
        hideTask?.cancel()
        guard !isError else { return }
        let task = DispatchWorkItem { [weak self] in self?.window?.isHidden = true }
        hideTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5, execute: task)
    }

    private func makeWindow(in scene: UIWindowScene) -> UIWindow {
        let window = PassThroughWindow(windowScene: scene)
        window.windowLevel = .alert + 100
        window.backgroundColor = .clear
        let controller = UIViewController()
        controller.view.backgroundColor = .clear
        window.rootViewController = controller
        label.font = .monospacedSystemFont(ofSize: 13, weight: .semibold)
        label.textColor = .white
        label.layer.cornerRadius = 14
        label.layer.masksToBounds = true
        label.translatesAutoresizingMaskIntoConstraints = false
        controller.view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: controller.view.centerXAnchor),
            label.topAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.topAnchor, constant: 4),
            label.heightAnchor.constraint(equalToConstant: 28),
            label.leadingAnchor.constraint(greaterThanOrEqualTo: controller.view.leadingAnchor, constant: 8),
            label.trailingAnchor.constraint(lessThanOrEqualTo: controller.view.trailingAnchor, constant: -8),
        ])
        return window
    }
}

private final class PassThroughWindow: UIWindow {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? { nil }
}
