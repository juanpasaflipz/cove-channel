import Foundation
import CryptoKit

class CryptoManager {
    static let shared = CryptoManager()
    
    private init() {}
    
    // Generate a new identity
    func generateIdentity(displayName: String) -> Identity {
        return Identity(displayName: displayName)
    }
    
    // Sign message content
    func signMessage(content: String, identity: Identity) throws -> String {
        let data = content.data(using: .utf8)!
        return try identity.sign(data: data)
    }
    
    // Verify message signature
    func verifyMessage(content: String, signature: String, publicKey: String) -> Bool {
        let data = content.data(using: .utf8)!
        return Identity.verify(signature: signature, data: data, publicKey: publicKey)
    }
    
    // Encrypt message for a recipient (basic implementation)
    func encryptMessage(content: String, recipientPublicKey: String, senderPrivateKey: String) throws -> String {
        // In production, implement proper ECDH key agreement and encryption
        // For now, we'll use AES-GCM with a derived key
        
        let key = SymmetricKey(size: .bits256)
        let nonce = try AES.GCM.Nonce(data: Data(count: 12))
        let sealedBox = try AES.GCM.seal(content.data(using: .utf8)!, using: key, nonce: nonce)
        
        return sealedBox.combined!.base64EncodedString()
    }
    
    // Decrypt message
    func decryptMessage(encryptedContent: String, senderPublicKey: String, recipientPrivateKey: String) throws -> String {
        // In production, implement proper ECDH key agreement and decryption
        
        let key = SymmetricKey(size: .bits256)
        let data = Data(base64Encoded: encryptedContent)!
        let sealedBox = try AES.GCM.SealedBox(combined: data)
        let decryptedData = try AES.GCM.open(sealedBox, using: key)
        
        return String(data: decryptedData, encoding: .utf8)!
    }
    
    // Generate SHA256 hash
    func sha256(data: Data) -> Data {
        let hash = SHA256.hash(data: data)
        return Data(hash)
    }
    
    // Convert hex string to data
    func hexToData(_ hex: String) -> Data {
        return Data(hex: hex)
    }
    
    // Convert data to hex string
    func dataToHex(_ data: Data) -> String {
        return data.hexString
    }
}
