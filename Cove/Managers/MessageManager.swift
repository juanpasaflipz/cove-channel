import Foundation
import Combine
import MultipeerConnectivity

class MessageManager: ObservableObject {
    @Published var messages: [Message] = []
    @Published var contacts: [Contact] = []
    @Published var identity: Identity?
    @Published var isBluetoothEnabled = false
    @Published var isNostrEnabled = false
    
    private let bluetoothManager = BluetoothManager()
    private let nostrClient = NostrClient()
    private let cryptoManager = CryptoManager.shared
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        loadOrCreateIdentity()
        setupBluetoothCallbacks()
        setupNostrCallbacks()
        loadMessages()
        loadContacts()
    }
    
    // MARK: - Identity Management
    
    private func loadOrCreateIdentity() {
        // Try to load existing identity from UserDefaults
        if let data = UserDefaults.standard.data(forKey: "userIdentity"),
           let savedIdentity = try? JSONDecoder().decode(Identity.self, from: data) {
            self.identity = savedIdentity
            print("✅ Loaded existing identity: \(savedIdentity.shortPublicKey)")
        } else {
            // Create new identity
            let newIdentity = cryptoManager.generateIdentity(displayName: "Anonymous")
            self.identity = newIdentity
            saveIdentity(newIdentity)
            print("✅ Created new identity: \(newIdentity.shortPublicKey)")
        }
    }
    
    private func saveIdentity(_ identity: Identity) {
        if let data = try? JSONEncoder().encode(identity) {
            UserDefaults.standard.set(data, forKey: "userIdentity")
        }
    }
    
    func updateDisplayName(_ name: String) {
        guard let identity = identity else { return }
        let updatedIdentity = Identity(displayName: name)
        self.identity = updatedIdentity
        saveIdentity(updatedIdentity)
    }
    
    // MARK: - Transport Management
    
    func startBluetooth() {
        bluetoothManager.startAdvertising()
        bluetoothManager.startBrowsing()
        isBluetoothEnabled = true
        print("🔵 Bluetooth mesh started")
    }
    
    func stopBluetooth() {
        bluetoothManager.stopAdvertising()
        bluetoothManager.stopBrowsing()
        isBluetoothEnabled = false
        print("🔵 Bluetooth mesh stopped")
    }
    
    func startNostr(relays: [String]? = nil) {
        nostrClient.connect(to: relays)
        subscribeToNostrEvents()
        isNostrEnabled = true
        print("🌐 Nostr client started")
    }
    
    func stopNostr() {
        nostrClient.disconnect()
        isNostrEnabled = false
        print("🌐 Nostr client stopped")
    }
    
    // MARK: - Bluetooth Setup
    
    private func setupBluetoothCallbacks() {
        bluetoothManager.onMessageReceived = { [weak self] data, peer in
            self?.handleBluetoothMessage(data, from: peer)
        }
        
        bluetoothManager.onPeerConnected = { [weak self] peer in
            self?.handlePeerConnected(peer)
        }
        
        bluetoothManager.onPeerDisconnected = { [weak self] peer in
            self?.handlePeerDisconnected(peer)
        }
    }
    
    private func handleBluetoothMessage(_ data: Data, from peer: MCPeerID) {
        guard let message = try? JSONDecoder().decode(Message.self, from: data) else {
            print("🔵 Failed to decode message from \(peer.displayName)")
            return
        }
        
        // Verify signature
        guard cryptoManager.verifyMessage(
            content: message.content,
            signature: message.signature,
            publicKey: message.senderPublicKey
        ) else {
            print("🔵 Invalid signature from \(peer.displayName)")
            return
        }
        
        DispatchQueue.main.async {
            self.addMessage(message)
            self.updateOrAddContact(publicKey: message.senderPublicKey, isOnlineBluetooth: true)
        }
    }
    
    private func handlePeerConnected(_ peer: MCPeerID) {
        print("🔵 Peer connected: \(peer.displayName)")
        // Optionally exchange public keys
    }
    
    private func handlePeerDisconnected(_ peer: MCPeerID) {
        print("🔵 Peer disconnected: \(peer.displayName)")
    }
    
    // MARK: - Nostr Setup
    
    private func setupNostrCallbacks() {
        nostrClient.onEventReceived = { [weak self] event in
            self?.handleNostrEvent(event)
        }
        
        nostrClient.onConnectionStatusChanged = { [weak self] isConnected in
            print("🌐 Nostr connection status: \(isConnected)")
        }
    }
    
    private func subscribeToNostrEvents() {
        guard let identity = identity else { return }
        
        // Subscribe to direct messages sent to us (kind 4)
        let dmFilter = NostrFilter(
            authors: nil,
            kinds: [4],
            since: Int(Date().timeIntervalSince1970) - 86400, // Last 24 hours
            limit: 100
        )
        
        nostrClient.subscribe(filter: dmFilter)
        
        // Subscribe to public messages we might be interested in (kind 1)
        let publicFilter = NostrFilter(
            kinds: [1],
            since: Int(Date().timeIntervalSince1970) - 3600, // Last hour
            limit: 50
        )
        
        nostrClient.subscribe(filter: publicFilter)
    }
    
    private func handleNostrEvent(_ event: NostrEvent) {
        print("🌐 Received Nostr event: \(event.id)")
        
        // Convert Nostr event to Message
        let message = Message(
            content: event.content,
            senderPublicKey: event.pubkey,
            receiverPublicKey: nil,
            signature: event.sig,
            transport: .nostr,
            nostrEventId: event.id
        )
        
        DispatchQueue.main.async {
            self.addMessage(message)
            self.updateOrAddContact(publicKey: event.pubkey, isOnlineNostr: true)
        }
    }
    
    // MARK: - Message Sending
    
    func sendMessage(content: String, to receiverPublicKey: String?, via transport: TransportType = .both) {
        guard let identity = identity else {
            print("❌ No identity available")
            return
        }
        
        do {
            // Sign the message
            let signature = try cryptoManager.signMessage(content: content, identity: identity)
            
            // Create message
            let message = Message(
                content: content,
                senderPublicKey: identity.publicKey,
                receiverPublicKey: receiverPublicKey,
                signature: signature,
                transport: transport
            )
            
            // Send via selected transports
            if transport == .bluetooth || transport == .both {
                sendViaBluetooth(message)
            }
            
            if transport == .nostr || transport == .both {
                sendViaNostr(message)
            }
            
            // Add to local messages
            addMessage(message)
            
        } catch {
            print("❌ Failed to send message: \(error.localizedDescription)")
        }
    }
    
    private func sendViaBluetooth(_ message: Message) {
        do {
            let data = try JSONEncoder().encode(message)
            try bluetoothManager.broadcastMessage(data)
            print("🔵 Message sent via Bluetooth")
        } catch {
            print("🔵 Failed to send via Bluetooth: \(error.localizedDescription)")
        }
    }
    
    private func sendViaNostr(_ message: Message) {
        guard let identity = identity else { return }
        
        do {
            // Create Nostr event (kind 1 for public messages)
            let event = try NostrEvent(
                content: message.content,
                pubkey: identity.publicKey,
                privateKey: identity.privateKey,
                kind: 1,
                tags: []
            )
            
            nostrClient.publishEvent(event)
            print("🌐 Message sent via Nostr")
        } catch {
            print("🌐 Failed to send via Nostr: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Message Management
    
    private func addMessage(_ message: Message) {
        // Check if message already exists
        guard !messages.contains(where: { $0.id == message.id }) else { return }
        
        messages.append(message)
        messages.sort { $0.timestamp < $1.timestamp }
        saveMessages()
    }
    
    private func saveMessages() {
        if let data = try? JSONEncoder().encode(messages) {
            UserDefaults.standard.set(data, forKey: "messages")
        }
    }
    
    private func loadMessages() {
        if let data = UserDefaults.standard.data(forKey: "messages"),
           let savedMessages = try? JSONDecoder().decode([Message].self, from: data) {
            self.messages = savedMessages
            print("✅ Loaded \(savedMessages.count) messages")
        }
    }
    
    func clearMessages() {
        messages.removeAll()
        UserDefaults.standard.removeObject(forKey: "messages")
    }
    
    // MARK: - Contact Management
    
    private func updateOrAddContact(publicKey: String, isOnlineBluetooth: Bool = false, isOnlineNostr: Bool = false) {
        if let index = contacts.firstIndex(where: { $0.publicKey == publicKey }) {
            contacts[index].isOnlineBluetooth = isOnlineBluetooth || contacts[index].isOnlineBluetooth
            contacts[index].isOnlineNostr = isOnlineNostr || contacts[index].isOnlineNostr
            contacts[index].lastSeen = Date()
        } else {
            var contact = Contact(publicKey: publicKey)
            contact.isOnlineBluetooth = isOnlineBluetooth
            contact.isOnlineNostr = isOnlineNostr
            contact.lastSeen = Date()
            contacts.append(contact)
        }
        saveContacts()
    }
    
    func addContact(publicKey: String, displayName: String? = nil) {
        guard !contacts.contains(where: { $0.publicKey == publicKey }) else { return }
        
        let contact = Contact(publicKey: publicKey, displayName: displayName)
        contacts.append(contact)
        saveContacts()
    }
    
    func updateContactName(publicKey: String, newName: String) {
        if let index = contacts.firstIndex(where: { $0.publicKey == publicKey }) {
            contacts[index].displayName = newName
            saveContacts()
        }
    }
    
    private func saveContacts() {
        if let data = try? JSONEncoder().encode(contacts) {
            UserDefaults.standard.set(data, forKey: "contacts")
        }
    }
    
    private func loadContacts() {
        if let data = UserDefaults.standard.data(forKey: "contacts"),
           let savedContacts = try? JSONDecoder().decode([Contact].self, from: data) {
            self.contacts = savedContacts
            print("✅ Loaded \(savedContacts.count) contacts")
        }
    }
    
    func getMessagesForContact(publicKey: String) -> [Message] {
        guard let identity = identity else { return [] }
        
        return messages.filter {
            ($0.senderPublicKey == publicKey && $0.receiverPublicKey == identity.publicKey) ||
            ($0.senderPublicKey == identity.publicKey && $0.receiverPublicKey == publicKey)
        }
    }
}
