import Foundation
import Security

/// API keys live in the iOS Keychain — never in source code or the Git repository.
enum KeychainStore {
    private static let service = "com.gignight.app.keys"

    static func string(for account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func set(_ value: String?, for account: String) {
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(base as CFDictionary)
        guard let value, !value.isEmpty, let data = value.data(using: .utf8) else { return }
        var item = base
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(item as CFDictionary, nil)
    }
}

enum AppSettings {
    static let defaultGeminiModel = "gemini-3.5-flash-lite"
    /// Models Google has retired for new keys; a saved value from this list falls back to the default.
    private static let retiredGeminiModels: Set<String> = ["gemini-2.5-flash", "gemini-2.0-flash", "gemini-1.5-flash"]

    static var geminiKey: String? {
        get { KeychainStore.string(for: "gemini").nonEmpty }
        set { KeychainStore.set(newValue?.trimmed, for: "gemini") }
    }

    static var ticketmasterKey: String? {
        get { KeychainStore.string(for: "ticketmaster").nonEmpty }
        set { KeychainStore.set(newValue?.trimmed, for: "ticketmaster") }
    }

    static var geminiModel: String {
        get {
            guard let saved = UserDefaults.standard.string(forKey: "geminiModel").nonEmpty,
                  !retiredGeminiModels.contains(saved) else { return defaultGeminiModel }
            return saved
        }
        set { UserDefaults.standard.set(newValue.trimmed, forKey: "geminiModel") }
    }

    static var homeCity: String {
        get { UserDefaults.standard.string(forKey: "homeCity").nonEmpty ?? "Montréal" }
        set { UserDefaults.standard.set(newValue.trimmed, forKey: "homeCity") }
    }

    static func gemini() throws -> GeminiService {
        guard let key = geminiKey else { throw APIError.missingKey(service: "Gemini") }
        return GeminiService(apiKey: key, model: geminiModel)
    }

    static func ticketmaster() throws -> TicketmasterService {
        guard let key = ticketmasterKey else { throw APIError.missingKey(service: "Ticketmaster") }
        return TicketmasterService(apiKey: key)
    }
}

extension Optional where Wrapped == String {
    var nonEmpty: String? {
        guard let value = self?.trimmed, !value.isEmpty else { return nil }
        return value
    }
}
