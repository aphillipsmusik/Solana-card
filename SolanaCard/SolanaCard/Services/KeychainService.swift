import Foundation
import Security

// MARK: - KeychainService
// Securely stores sensitive card data (CVV, full PAN) in the iOS Keychain.

final class KeychainService {

    static let shared = KeychainService()
    private init() {}

    private let service = "com.solanacard.app"

    // MARK: - Save

    @discardableResult
    func save(_ value: String, forKey key: String) -> Bool {
        guard let data = value.data(using: .utf8) else { return false }

        // Delete any existing item
        delete(forKey: key)

        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String:   data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }

    // MARK: - Load

    func load(forKey key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String:  true,
            kSecMatchLimit as String:  kSecMatchLimitOne
        ]

        var dataRef: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &dataRef)

        guard status == errSecSuccess,
              let data = dataRef as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }
        return value
    }

    // MARK: - Delete

    @discardableResult
    func delete(forKey key: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    // MARK: - Card-Specific Keys

    enum CardKey {
        static let pan = "card_pan"
        static let cvv = "card_cvv"
        static let pin = "card_pin"
    }

    func saveCardDetails(pan: String, cvv: String) {
        save(pan, forKey: CardKey.pan)
        save(cvv, forKey: CardKey.cvv)
    }

    func loadPAN() -> String? { load(forKey: CardKey.pan) }
    func loadCVV() -> String? { load(forKey: CardKey.cvv) }

    func clearCardDetails() {
        delete(forKey: CardKey.pan)
        delete(forKey: CardKey.cvv)
        delete(forKey: CardKey.pin)
    }
}
