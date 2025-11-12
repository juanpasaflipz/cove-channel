import Foundation
import MultipeerConnectivity

class BluetoothManager: NSObject, ObservableObject {
    private let serviceType = "meshnostr"
    private var peerID: MCPeerID!
    private var session: MCSession!
    private var advertiser: MCNearbyServiceAdvertiser!
    private var browser: MCNearbyServiceBrowser!
    
    @Published var connectedPeers: [MCPeerID] = []
    @Published var discoveredPeers: [MCPeerID] = []
    @Published var isAdvertising = false
    @Published var isBrowsing = false
    
    var onMessageReceived: ((Data, MCPeerID) -> Void)?
    var onPeerConnected: ((MCPeerID) -> Void)?
    var onPeerDisconnected: ((MCPeerID) -> Void)?
    
    override init() {
        super.init()
        setupMultipeerConnectivity()
    }
    
    private func setupMultipeerConnectivity() {
        // Create peer ID with device name
        peerID = MCPeerID(displayName: UIDevice.current.name)
        
        // Create session
        session = MCSession(peer: peerID, securityIdentity: nil, encryptionPreference: .required)
        session.delegate = self
        
        // Create advertiser
        advertiser = MCNearbyServiceAdvertiser(peer: peerID, discoveryInfo: nil, serviceType: serviceType)
        advertiser.delegate = self
        
        // Create browser
        browser = MCNearbyServiceBrowser(peer: peerID, serviceType: serviceType)
        browser.delegate = self
    }
    
    // Start advertising
    func startAdvertising(with metadata: [String: String] = [:]) {
        advertiser.startAdvertisingPeer()
        isAdvertising = true
        print("🔵 Started advertising on Bluetooth mesh")
    }
    
    // Stop advertising
    func stopAdvertising() {
        advertiser.stopAdvertisingPeer()
        isAdvertising = false
        print("🔵 Stopped advertising on Bluetooth mesh")
    }
    
    // Start browsing for peers
    func startBrowsing() {
        browser.startBrowsingForPeers()
        isBrowsing = true
        print("🔵 Started browsing for Bluetooth peers")
    }
    
    // Stop browsing
    func stopBrowsing() {
        browser.stopBrowsingForPeers()
        isBrowsing = false
        print("🔵 Stopped browsing for Bluetooth peers")
    }
    
    // Send message to specific peer
    func sendMessage(_ data: Data, to peer: MCPeerID) throws {
        try session.send(data, toPeers: [peer], with: .reliable)
        print("🔵 Sent message to \(peer.displayName)")
    }
    
    // Broadcast message to all connected peers
    func broadcastMessage(_ data: Data) throws {
        guard !connectedPeers.isEmpty else {
            throw NSError(domain: "BluetoothManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "No connected peers"])
        }
        try session.send(data, toPeers: connectedPeers, with: .reliable)
        print("🔵 Broadcast message to \(connectedPeers.count) peers")
    }
    
    // Disconnect from all peers
    func disconnect() {
        session.disconnect()
        connectedPeers.removeAll()
        discoveredPeers.removeAll()
    }
}

// MARK: - MCSessionDelegate
extension BluetoothManager: MCSessionDelegate {
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        DispatchQueue.main.async {
            switch state {
            case .connected:
                print("🔵 Connected to \(peerID.displayName)")
                if !self.connectedPeers.contains(peerID) {
                    self.connectedPeers.append(peerID)
                    self.onPeerConnected?(peerID)
                }
                
            case .connecting:
                print("🔵 Connecting to \(peerID.displayName)")
                
            case .notConnected:
                print("🔵 Disconnected from \(peerID.displayName)")
                self.connectedPeers.removeAll { $0 == peerID }
                self.onPeerDisconnected?(peerID)
                
            @unknown default:
                break
            }
        }
    }
    
    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        DispatchQueue.main.async {
            print("🔵 Received data from \(peerID.displayName): \(data.count) bytes")
            self.onMessageReceived?(data, peerID)
        }
    }
    
    func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {
        // Not used for messaging
    }
    
    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {
        // Not used for messaging
    }
    
    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {
        // Not used for messaging
    }
}

// MARK: - MCNearbyServiceAdvertiserDelegate
extension BluetoothManager: MCNearbyServiceAdvertiserDelegate {
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        print("🔵 Received invitation from \(peerID.displayName)")
        // Automatically accept all invitations
        invitationHandler(true, session)
    }
    
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: Error) {
        print("🔵 Failed to start advertising: \(error.localizedDescription)")
        DispatchQueue.main.async {
            self.isAdvertising = false
        }
    }
}

// MARK: - MCNearbyServiceBrowserDelegate
extension BluetoothManager: MCNearbyServiceBrowserDelegate {
    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String : String]?) {
        print("🔵 Discovered peer: \(peerID.displayName)")
        DispatchQueue.main.async {
            if !self.discoveredPeers.contains(peerID) {
                self.discoveredPeers.append(peerID)
            }
            // Automatically invite discovered peers
            browser.invitePeer(peerID, to: self.session, withContext: nil, timeout: 30)
        }
    }
    
    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        print("🔵 Lost peer: \(peerID.displayName)")
        DispatchQueue.main.async {
            self.discoveredPeers.removeAll { $0 == peerID }
        }
    }
    
    func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
        print("🔵 Failed to start browsing: \(error.localizedDescription)")
        DispatchQueue.main.async {
            self.isBrowsing = false
        }
    }
}
