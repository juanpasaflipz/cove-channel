import Foundation
import CryptoKit

struct Identity: Codable, Identifiable {
    let id: UUID
    let publicKey: String
    let privateKey: String
    let displayName: String
    let createdAt: Date
    
    // Nostr public key format (hex)
    var nostrPublicKey: String {
        publicKey
    }
    
    // Short display format
    var shortPublicKey: String {
        String(publicKey.prefix(8)) + "..." + String(publicKey.suffix(8))
    }
    
    init(displayName: String) {
        self.id = UUID()
        self.displayName = displayName
        self.createdAt = Date()
        
        // Generate secp256k1 keypair (Nostr uses secp256k1)
        // For simplicity, we're using P256 here. In production, use secp256k1
        let privateKeyData = P256.Signing.PrivateKey()
        self.privateKey = privateKeyData.rawRepresentation.hexString
        self.publicKey = privateKeyData.publicKey.rawRepresentation.hexString
    }
    
    // Sign data with private key
    func sign(data: Data) throws -> String {
        let privateKeyData = Data(hex: privateKey)
        let key = try P256.Signing.PrivateKey(rawRepresentation: privateKeyData)
        let signature = try key.signature(for: data)
        return signature.rawRepresentation.hexString
    }
    
    // Verify signature
    static func verify(signature: String, data: Data, publicKey: String) -> Bool {
        do {
            let publicKeyData = Data(hex: publicKey)
            let key = try P256.Signing.PublicKey(rawRepresentation: publicKeyData)
            let signatureData = Data(hex: signature)
            let sig = try P256.Signing.ECDSASignature(rawRepresentation: signatureData)
            return key.isValidSignature(sig, for: data)
        } catch {
            return false
        }
    }
}

// Extensions for hex conversion
extension Data {
    var hexString: String {
        map { String(format: "%02hhx", $0) }.joined()
    }
    
    init(hex: String) {
        let len = hex.count / 2
        var data = Data(capacity: len)
        for i in 0..<len {
            let j = hex.index(hex.startIndex, offsetBy: i*2)
            let k = hex.index(j, offsetBy: 2)
            let bytes = hex[j..<k]
            if let num = UInt8(bytes, radix: 16) {
                data.append(num)
            }
        }
        self = data
    }
}
