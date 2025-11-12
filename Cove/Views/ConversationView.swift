import SwiftUI

struct ConversationView: View {
    let contact: Contact
    @EnvironmentObject var messageManager: MessageManager
    @State private var messageText = ""
    @State private var messages: [Message] = []
    @FocusState private var isInputFocused: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            // Messages List
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(messages) { message in
                            MessageBubble(
                                message: message,
                                isFromMe: message.senderPublicKey == messageManager.identity?.publicKey
                            )
                            .id(message.id)
                        }
                    }
                    .padding()
                }
                .onChange(of: messages.count) { _ in
                    if let lastMessage = messages.last {
                        withAnimation {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
            }
            
            // Message Input
            HStack(alignment: .bottom, spacing: 12) {
                TextField("Message", text: $messageText, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .lineLimit(1...5)
                    .focused($isInputFocused)
                
                Button(action: sendMessage) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundColor(messageText.isEmpty ? .gray : .blue)
                }
                .disabled(messageText.isEmpty)
            }
            .padding()
            .background(Color(.systemBackground))
        }
        .navigationTitle(contact.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text(contact.displayName)
                        .font(.headline)
                    Text(contact.connectionStatus)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .onAppear {
            loadMessages()
        }
        .onReceive(messageManager.$messages) { _ in
            loadMessages()
        }
    }
    
    private func loadMessages() {
        messages = messageManager.getMessagesForContact(publicKey: contact.publicKey)
    }
    
    private func sendMessage() {
        guard !messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        // Determine transport based on contact availability
        let transport: TransportType
        if contact.isOnlineBluetooth && contact.isOnlineNostr {
            transport = .both
        } else if contact.isOnlineBluetooth {
            transport = .bluetooth
        } else if contact.isOnlineNostr {
            transport = .nostr
        } else {
            transport = .both // Try both if offline
        }
        
        messageManager.sendMessage(
            content: messageText,
            to: contact.publicKey,
            via: transport
        )
        
        messageText = ""
        isInputFocused = true
    }
}

struct ConversationView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            ConversationView(contact: Contact(publicKey: "abc123def456"))
                .environmentObject(MessageManager())
        }
    }
}
