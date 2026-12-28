import Foundation
import Security

/// The sign-in token of the account.
enum Keychain {
    struct Failure: Error { let status: OSStatus }

    private static var item: [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: "com.example.readinglist", kSecAttrAccount: "token"]
    }

    static func save(_ token: String) throws {
        delete()
        var new = item
        new[kSecValueData] = Data(token.utf8)
        new[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlock
        let status = SecItemAdd(new as CFDictionary, nil)
        guard status == errSecSuccess else { throw Failure(status: status) }
    }

    static func token() -> String? {
        var query = item
        query[kSecReturnData] = true
        var found: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess, let data = found as? Data else { return nil }
        return String(decoding: data, as: UTF8.self)
    }

    static func delete() {
        SecItemDelete(item as CFDictionary)
    }
}
