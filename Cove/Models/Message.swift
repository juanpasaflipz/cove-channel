import Foundation

enum TransportType: String, Codable {
    case bluetooth = "bluetooth"
    case nostr = "nostr"
    case both = "both"
}

enum MessageStatus: String, Codable {
    case sending
    case sent
    case delivered
    case failed
}

struct Message: Identifiable, Codable, Hashable {
    let id: UUID
    let content: String
    let senderPublicKey: String
    let receiverPublicKey: String?
    let timestamp: Date
    let signature: String
    var status: MessageStatus
    let transport: TransportType
    let nostrEventId: String?
    
    var isFromMe: Bool {
        // Will be determined by comparing with current identity
        false
    }
    
    var displayTime: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: timestamp)
    }
    
    init(
        content: String,
        senderPublicKey: String,
        receiverPublicKey: String?,
        signature: String,
        transport: TransportType,
        nostrEventId: String? = nil
    ) {
        self.id = UUID()
        self.content = content
        self.senderPublicKey = senderPublicKey
        self.receiverPublicKey = receiverPublicKey
        self.timestamp = Date()
        self.signature = signature
        self.status = .sending
        self.transport = transport
        self.nostrEventId = nostrEventId
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: Message, rhs: Message) -> Bool {
        lhs.id == rhs.id
    }
}

// Nostr Event structure
struct NostrEvent: Codable {
    let id: String
    let pubkey: String
    let created_at: Int
    let kind: Int
    let tags: [[String]]
    let content: String
    let sig: String
    
    init(content: String, pubkey: String, privateKey: String, kind: Int = 1, tags: [[String]] = []) throws {
        self.pubkey = pubkey
        self.created_at = Int(Date().timeIntervalSince1970)
        self.kind = kind
        self.tags = tags
        self.content = content
        
        // Create event ID (SHA256 hash of serialized event data)
        let serialized = """
        [0,"\(pubkey)",\(created_at),\(kind),\(tags),"\(content)"]
        """
        
        let data = serialized.data(using: .utf8)!
        let hash = SHA256.hash(data: data)
        self.id = Data(hash).hexString
        
        // Sign the event ID
        let idData = Data(hex: self.id)
        let privateKeyData = Data(hex: privateKey)
        let key = try P256.Signing.PrivateKey(rawRepresentation: privateKeyData)
        let signature = try key.signature(for: idData)
        self.sig = signature.rawRepresentation.hexString
    }
}

import CryptoKit

extension SHA256 {
    static func hash(data: Data) -> SHA256.Digest {
        return SHA256.hash(data: data)
    }
}
