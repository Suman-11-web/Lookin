import Foundation
import CryptoKit
import Security
import LocalAuthentication

/// Manages AES-256-GCM encryption for face embeddings and the Mac login password.
/// The 256-bit master key is stored in the macOS Keychain and gated by Touch ID / device password.
@MainActor
public final class VaultManager: ObservableObject {
    public static let shared = VaultManager()

    @Published public private(set) var isSessionAuthorized: Bool = false
    @Published public private(set) var hasStoredPassword: Bool = false
    @Published public private(set) var identities: [FaceIdentity] = []
    @Published public private(set) var lastError: String? = nil

    private var cachedKey: SymmetricKey?
    private var autoLockTimer: Timer?

    private let keychainService = "com.lookin.mac.vault"
    private let keychainAccount = "master-aes256-key"

    private var appSupportDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("Lookin", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private var identitiesFileURL: URL {
        appSupportDirectory.appendingPathComponent("identities.enc")
    }

    private var passwordFileURL: URL {
        appSupportDirectory.appendingPathComponent("credentials.enc")
    }

    private init() {
        refreshFileFlags()
    }

    public func refreshFileFlags() {
        hasStoredPassword = FileManager.default.fileExists(atPath: passwordFileURL.path)
    }

    // MARK: - Session Authorization (Touch ID / Device Password Gate)

    public func authorizeSession(
        reason: String = "Unlock Lookin's encrypted face vault",
        autoLockTimeout: AutoLockTimeout = .fourHours
    ) async -> Bool {
        if cachedKey != nil {
            isSessionAuthorized = true
            scheduleAutoLock(timeout: autoLockTimeout)
            return true
        }

        let context = LAContext()
        context.localizedCancelTitle = "Cancel"
        var authError: NSError?

        let canEvaluate = context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &authError)
        if canEvaluate {
            do {
                let success = try await context.evaluatePolicy(
                    .deviceOwnerAuthentication,
                    localizedReason: reason
                )
                guard success else {
                    lastError = "Authentication cancelled."
                    return false
                }
            } catch {
                lastError = "Authentication failed: \(error.localizedDescription)"
                return false
            }
        }

        do {
            let key = try loadOrCreateMasterKey()
            self.cachedKey = key
            self.isSessionAuthorized = true
            self.lastError = nil
            try loadIdentitiesFromDisk(using: key)
            refreshFileFlags()
            scheduleAutoLock(timeout: autoLockTimeout)
            return true
        } catch {
            lastError = "Vault key error: \(error.localizedDescription)"
            return false
        }
    }

    public func lockSession() {
        cachedKey = nil
        isSessionAuthorized = false
        autoLockTimer?.invalidate()
        autoLockTimer = nil
    }

    public func scheduleAutoLock(timeout: AutoLockTimeout) {
        autoLockTimer?.invalidate()
        autoLockTimer = nil
        guard timeout.rawValue > 0, isSessionAuthorized else { return }
        autoLockTimer = Timer.scheduledTimer(
            withTimeInterval: TimeInterval(timeout.rawValue),
            repeats: false
        ) { [weak self] _ in
            Task { @MainActor in
                self?.lockSession()
            }
        }
    }

    // MARK: - Encrypted Password Storage

    public func saveMacPassword(_ password: String) throws {
        guard let key = cachedKey else {
            throw VaultError.sessionLocked
        }
        let data = Data(password.utf8)
        let sealed = try AES.GCM.seal(data, using: key)
        guard let combined = sealed.combined else {
            throw VaultError.encryptionFailed
        }
        try combined.write(to: passwordFileURL, options: [.atomic, .completeFileProtection])
        hasStoredPassword = true
    }

    public func retrieveMacPassword() throws -> String {
        guard let key = cachedKey else {
            throw VaultError.sessionLocked
        }
        guard FileManager.default.fileExists(atPath: passwordFileURL.path) else {
            throw VaultError.noPasswordStored
        }
        let combined = try Data(contentsOf: passwordFileURL)
        let box = try AES.GCM.SealedBox(combined: combined)
        let decrypted = try AES.GCM.open(box, using: key)
        guard let password = String(data: decrypted, encoding: .utf8) else {
            throw VaultError.decryptionFailed
        }
        return password
    }

    public func deleteMacPassword() {
        try? FileManager.default.removeItem(at: passwordFileURL)
        hasStoredPassword = false
    }

    // MARK: - Encrypted Face Identities Storage

    public func addIdentity(_ identity: FaceIdentity) throws {
        guard let key = cachedKey else { throw VaultError.sessionLocked }
        identities.append(identity)
        try persistIdentities(using: key)
    }

    public func toggleIdentity(id: UUID) throws {
        guard let key = cachedKey else { throw VaultError.sessionLocked }
        guard let idx = identities.firstIndex(where: { $0.id == id }) else { return }
        identities[idx].isEnabled.toggle()
        identities[idx].updatedAt = Date()
        try persistIdentities(using: key)
    }

    public func renameIdentity(id: UUID, newName: String) throws {
        guard let key = cachedKey else { throw VaultError.sessionLocked }
        guard let idx = identities.firstIndex(where: { $0.id == id }) else { return }
        identities[idx].name = newName
        identities[idx].updatedAt = Date()
        try persistIdentities(using: key)
    }

    public func deleteIdentity(id: UUID) throws {
        guard let key = cachedKey else { throw VaultError.sessionLocked }
        identities.removeAll { $0.id == id }
        try persistIdentities(using: key)
    }

    public func wipeAllData() {
        lockSession()
        identities = []
        try? FileManager.default.removeItem(at: identitiesFileURL)
        try? FileManager.default.removeItem(at: passwordFileURL)
        deleteMasterKeyFromKeychain()
        hasStoredPassword = false
    }

    // MARK: - Private Keychain & Disk Helpers

    private func persistIdentities(using key: SymmetricKey) throws {
        let encoded = try JSONEncoder().encode(identities)
        let sealed = try AES.GCM.seal(encoded, using: key)
        guard let combined = sealed.combined else { throw VaultError.encryptionFailed }
        try combined.write(to: identitiesFileURL, options: [.atomic, .completeFileProtection])
    }

    private func loadIdentitiesFromDisk(using key: SymmetricKey) throws {
        guard FileManager.default.fileExists(atPath: identitiesFileURL.path) else {
            self.identities = []
            return
        }
        let combined = try Data(contentsOf: identitiesFileURL)
        let box = try AES.GCM.SealedBox(combined: combined)
        let decrypted = try AES.GCM.open(box, using: key)
        self.identities = try JSONDecoder().decode([FaceIdentity].self, from: decrypted)
    }

    private func loadOrCreateMasterKey() throws -> SymmetricKey {
        if let existing = readMasterKeyFromKeychain() {
            return SymmetricKey(data: existing)
        }
        let newKey = SymmetricKey(size: .bits256)
        let rawData = newKey.withUnsafeBytes { Data($0) }
        try storeMasterKeyInKeychain(rawData)
        return newKey
    }

    private func readMasterKeyFromKeychain() -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else {
            return nil
        }
        return data
    }

    private func storeMasterKeyInKeychain(_ keyData: Data) throws {
        deleteMasterKeyFromKeychain()
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            kSecValueData as String: keyData
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw VaultError.keychainError(status)
        }
    }

    private func deleteMasterKeyFromKeychain() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        SecItemDelete(query as CFDictionary)
    }
}

public enum VaultError: LocalizedError {
    case sessionLocked
    case noPasswordStored
    case encryptionFailed
    case decryptionFailed
    case keychainError(OSStatus)

    public var errorDescription: String? {
        switch self {
        case .sessionLocked: return "Lookin vault session is locked. Authenticate with Touch ID first."
        case .noPasswordStored: return "No Mac password has been saved yet."
        case .encryptionFailed: return "Failed to encrypt data with AES-256-GCM."
        case .decryptionFailed: return "Failed to decrypt data."
        case .keychainError(let code): return "Keychain error (OSStatus \(code))."
        }
    }
}
