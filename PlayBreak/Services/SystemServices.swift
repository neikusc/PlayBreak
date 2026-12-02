import AppKit
import Security
import CryptoKit
import ServiceManagement
import UserNotifications

/// Require both the expected identifier and actual bundle metadata; never match by window title.
enum RobloxIdentity {
    static func matches(_ app: NSRunningApplication) -> Bool {
        guard app.bundleIdentifier == "com.roblox.RobloxPlayer", let url = app.bundleURL,
              let bundle = Bundle(url: url), bundle.bundleIdentifier == app.bundleIdentifier else { return false }
        return bundle.object(forInfoDictionaryKey: "CFBundleExecutable") as? String == "RobloxPlayer"
    }
    static var installedDescription: String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.roblox.RobloxPlayer"),
              let bundle = Bundle(url: url) else { return "Roblox not found. Install the desktop player to verify detection." }
        return "Detected bundle: \(bundle.bundleIdentifier ?? "unknown") at \(url.path)"
    }
}

@MainActor
final class AppMonitor {
    private var observers: [NSObjectProtocol] = []
    init(change: @escaping () -> Void, sleep: @escaping () -> Void, wake: @escaping () -> Void) {
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification, NSWorkspace.didActivateApplicationNotification, NSWorkspace.didHideApplicationNotification] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { _ in MainActor.assumeIsolated { change() } })
        }
        observers.append(center.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { _ in MainActor.assumeIsolated { sleep() } })
        observers.append(center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in MainActor.assumeIsolated { wake() } })
    }
    deinit { for token in observers { NSWorkspace.shared.notificationCenter.removeObserver(token) } }
}

enum KeychainManager {
    static let service = "com.kientrinh.PlayBreak.parent"
    static func query(service: String) -> [String: Any] { [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: "parent"] }
    static func read(service: String = service) throws -> Data? {
        var q = query(service: service); q[kSecReturnData as String] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(q as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
        return result as? Data
    }
    static func verify(_ pin: String, service: String = service) throws -> Bool {
        guard let saved = try read(service: service), saved.count == 48 else { return false }
        return saved.suffix(32) == Data(SHA256.hash(data: saved.prefix(16) + Data(pin.utf8)))
    }
    static func set(_ pin: String, service: String = service) throws {
        if pin.isEmpty {
            let status = SecItemDelete(query(service: service) as CFDictionary)
            guard status == errSecSuccess || status == errSecItemNotFound else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
            return
        }
        var salt = Data(count: 16)
        let status = salt.withUnsafeMutableBytes { buffer in
            guard let address = buffer.baseAddress else { return errSecParam }
            return SecRandomCopyBytes(kSecRandomDefault, 16, address) }
        guard status == errSecSuccess else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
        let data = salt + Data(SHA256.hash(data: salt + Data(pin.utf8)))
        let update = SecItemUpdate(query(service: service) as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if update == errSecItemNotFound {
            var q = query(service: service); q[kSecValueData as String] = data; q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            let add = SecItemAdd(q as CFDictionary, nil)
            guard add == errSecSuccess else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(add)) }
        } else if update != errSecSuccess { throw NSError(domain: NSOSStatusErrorDomain, code: Int(update)) }
    }
}
