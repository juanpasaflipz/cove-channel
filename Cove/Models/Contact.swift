import Foundation

struct Contact: Identifiable, Codable, Hashable {
    let id: UUID
    let publicKey: String
    var displayName: String
    var lastSeen: Date?
    var isOnlineBluetooth: Bool
    var isOnlineNostr: Bool
    let addedAt: Date
    
    var shortPublicKey: String {
        String(publicKey.prefix(8)) + "..." + String(publicKey.suffix(8))
    }
    
    var isOnline: Bool {
        isOnlineBluetooth || isOnlineNostr
    }
    
    var connectionStatus: String {
        if isOnlineBluetooth && isOnlineNostr {
            return "📶 Bluetooth + Nostr"
        } else if isOnlineBluetooth {
            return "📶 Bluetooth"
        } else if isOnlineNostr {
            return "🌐 Nostr"
        } else {
            return "Offline"
        }
    }
    
    init(publicKey: String, displayName: String? = nil) {
        self.id = UUID()
        self.publicKey = publicKey
        self.displayName = displayName ?? "User \(publicKey.prefix(8))"
        self.addedAt = Date()
        self.isOnlineBluetooth = false
        self.isOnlineNostr = false
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(publicKey)
    }
    
    static func == (lhs: Contact, rhs: Contact) -> Bool {
        lhs.publicKey == rhs.publicKey
    }
}
