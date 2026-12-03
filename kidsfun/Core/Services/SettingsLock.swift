import Foundation
import Observation
#if canImport(LocalAuthentication) && !os(tvOS)
import LocalAuthentication
#endif

/// Keeps kids out of Settings: unlocking needs Face ID, Touch ID or the device passcode.
/// tvOS has no equivalent API, so Settings there is not locked.
@Observable
final class SettingsLock {
    private(set) var isUnlocked = false
    /// Why the last attempt failed, unless the person simply cancelled.
    private(set) var failureMessage: String?

    func unlock() async {
        guard !isUnlocked else { return }
        failureMessage = nil
        #if canImport(LocalAuthentication) && !os(tvOS)
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            // With no passcode set there is nothing to ask for (and nothing protecting the device either).
            if (error as? LAError)?.code == .passcodeNotSet {
                isUnlocked = true
            } else {
                failureMessage = error?.localizedDescription
            }
            return
        }
        do {
            isUnlocked = try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Open Settings")
        } catch {
            if (error as? LAError)?.code != .userCancel {
                failureMessage = error.localizedDescription
            }
        }
        #else
        isUnlocked = true
        #endif
    }

    func lock() {
        isUnlocked = false
        failureMessage = nil
    }
}
