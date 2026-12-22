import Foundation
import Security

// Keep the value off the command line, terminal and restore log.
let input = FileHandle.standardInput.readDataToEndOfFile()
guard let value = String(data: input, encoding: .utf8)?.trimmingCharacters(in: .newlines),
      !value.isEmpty else { exit(1) }
let attributes: [String: Any] = [
    kSecClass as String: kSecClassGenericPassword,
    kSecAttrAccount as String: NSUserName(),
    kSecAttrService as String: "openrouter-api-key",
    kSecValueData as String: Data(value.utf8)
]
guard SecItemAdd(attributes as CFDictionary, nil) == errSecSuccess else { exit(1) }
