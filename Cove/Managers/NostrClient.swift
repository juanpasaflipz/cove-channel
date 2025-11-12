import Foundation
import Combine

class NostrClient: NSObject, ObservableObject {
    @Published var isConnected = false
    @Published var connectedRelays: [String] = []
    
    private var webSocketTasks: [String: URLSessionWebSocketTask] = [:]
    private var urlSession: URLSession!
    private var subscriptions: [String: String] = [:] // subscriptionId -> filter
    
    var onEventReceived: ((NostrEvent) -> Void)?
    var onConnectionStatusChanged: ((Bool) -> Void)?
    
    // Default public Nostr relays
    private let defaultRelays = [
        "wss://relay.damus.io",
        "wss://relay.nostr.band",
        "wss://nos.lol"
    ]
    
    override init() {
        super.init()
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 30
        urlSession = URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
    }
    
    // Connect to relays
    func connect(to relays: [String]? = nil) {
        let relaysToConnect = relays ?? defaultRelays
        
        for relayURL in relaysToConnect {
            connectToRelay(relayURL)
        }
    }
    
    // Connect to a single relay
    private func connectToRelay(_ relayURL: String) {
        guard let url = URL(string: relayURL) else { return }
        
        print("🌐 Connecting to Nostr relay: \(relayURL)")
        
        let task = urlSession.webSocketTask(with: url)
        task.resume()
        
        webSocketTasks[relayURL] = task
        receiveMessage(from: task, relayURL: relayURL)
        
        DispatchQueue.main.async {
            self.connectedRelays.append(relayURL)
            self.isConnected = !self.connectedRelays.isEmpty
            self.onConnectionStatusChanged?(self.isConnected)
        }
    }
    
    // Disconnect from all relays
    func disconnect() {
        for (relayURL, task) in webSocketTasks {
            task.cancel(with: .goingAway, reason: nil)
            print("🌐 Disconnected from \(relayURL)")
        }
        webSocketTasks.removeAll()
        subscriptions.removeAll()
        
        DispatchQueue.main.async {
            self.connectedRelays.removeAll()
            self.isConnected = false
            self.onConnectionStatusChanged?(false)
        }
    }
    
    // Publish event to all connected relays
    func publishEvent(_ event: NostrEvent) {
        let message = ["EVENT", event] as [Any]
        
        guard let jsonData = try? JSONSerialization.data(withJSONObject: message),
              let jsonString = String(data: jsonData, encoding: .utf8) else {
            print("🌐 Failed to serialize event")
            return
        }
        
        for (relayURL, task) in webSocketTasks {
            let message = URLSessionWebSocketTask.Message.string(jsonString)
            task.send(message) { error in
                if let error = error {
                    print("🌐 Failed to send to \(relayURL): \(error.localizedDescription)")
                } else {
                    print("🌐 Event published to \(relayURL)")
                }
            }
        }
    }
    
    // Subscribe to events matching filters
    func subscribe(filter: NostrFilter) -> String {
        let subscriptionId = UUID().uuidString
        
        let message: [Any] = ["REQ", subscriptionId, filter.toDictionary()]
        
        guard let jsonData = try? JSONSerialization.data(withJSONObject: message),
              let jsonString = String(data: jsonData, encoding: .utf8) else {
            return subscriptionId
        }
        
        subscriptions[subscriptionId] = jsonString
        
        for (relayURL, task) in webSocketTasks {
            let message = URLSessionWebSocketTask.Message.string(jsonString)
            task.send(message) { error in
                if let error = error {
                    print("🌐 Failed to subscribe to \(relayURL): \(error.localizedDescription)")
                } else {
                    print("🌐 Subscribed to \(relayURL) with filter")
                }
            }
        }
        
        return subscriptionId
    }
    
    // Unsubscribe
    func unsubscribe(subscriptionId: String) {
        subscriptions.removeValue(forKey: subscriptionId)
        
        let message = ["CLOSE", subscriptionId]
        guard let jsonData = try? JSONSerialization.data(withJSONObject: message),
              let jsonString = String(data: jsonData, encoding: .utf8) else {
            return
        }
        
        for task in webSocketTasks.values {
            task.send(.string(jsonString)) { _ in }
        }
    }
    
    // Receive messages from relay
    private func receiveMessage(from task: URLSessionWebSocketTask, relayURL: String) {
        task.receive { [weak self] result in
            guard let self = self else { return }
            
            switch result {
            case .success(let message):
                switch message {
                case .string(let text):
                    self.handleMessage(text, from: relayURL)
                case .data(let data):
                    if let text = String(data: data, encoding: .utf8) {
                        self.handleMessage(text, from: relayURL)
                    }
                @unknown default:
                    break
                }
                
                // Continue receiving
                self.receiveMessage(from: task, relayURL: relayURL)
                
            case .failure(let error):
                print("🌐 Receive error from \(relayURL): \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self.connectedRelays.removeAll { $0 == relayURL }
                    self.webSocketTasks.removeValue(forKey: relayURL)
                    self.isConnected = !self.connectedRelays.isEmpty
                    self.onConnectionStatusChanged?(self.isConnected)
                }
            }
        }
    }
    
    // Handle received message
    private func handleMessage(_ text: String, from relayURL: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [Any],
              let messageType = json.first as? String else {
            return
        }
        
        switch messageType {
        case "EVENT":
            if json.count >= 3,
               let eventData = try? JSONSerialization.data(withJSONObject: json[2]),
               let event = try? JSONDecoder().decode(NostrEvent.self, from: eventData) {
                print("🌐 Received event from \(relayURL)")
                onEventReceived?(event)
            }
            
        case "NOTICE":
            if let notice = json[1] as? String {
                print("🌐 Notice from \(relayURL): \(notice)")
            }
            
        case "OK":
            if json.count >= 3,
               let eventId = json[1] as? String,
               let accepted = json[2] as? Bool {
                print("🌐 Event \(eventId) \(accepted ? "accepted" : "rejected") by \(relayURL)")
            }
            
        default:
            break
        }
    }
}

// MARK: - URLSessionWebSocketDelegate
extension NostrClient: URLSessionWebSocketDelegate {
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
        print("🌐 WebSocket connection opened")
    }
    
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        print("🌐 WebSocket connection closed")
    }
}

// MARK: - Nostr Filter
struct NostrFilter: Codable {
    var ids: [String]?
    var authors: [String]?
    var kinds: [Int]?
    var since: Int?
    var until: Int?
    var limit: Int?
    
    func toDictionary() -> [String: Any] {
        var dict: [String: Any] = [:]
        if let ids = ids { dict["ids"] = ids }
        if let authors = authors { dict["authors"] = authors }
        if let kinds = kinds { dict["kinds"] = kinds }
        if let since = since { dict["since"] = since }
        if let until = until { dict["until"] = until }
        if let limit = limit { dict["limit"] = limit }
        return dict
    }
}
