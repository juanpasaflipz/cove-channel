import SwiftUI

struct ContentView: View {
    @EnvironmentObject var messageManager: MessageManager
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Messages/Conversations Tab
            NavigationView {
                ConversationListView()
            }
            .tabItem {
                Label("Messages", systemImage: "message.fill")
            }
            .tag(0)
            
            // Contacts Tab
            NavigationView {
                ContactsView()
            }
            .tabItem {
                Label("Contacts", systemImage: "person.2.fill")
            }
            .tag(1)
            
            // Settings Tab
            NavigationView {
                SettingsView()
            }
            .tabItem {
                Label("Settings", systemImage: "gear")
            }
            .tag(2)
        }
        .onAppear {
            // Auto-start both transports on app launch
            messageManager.startBluetooth()
            messageManager.startNostr()
        }
    }
}

struct ConversationListView: View {
    @EnvironmentObject var messageManager: MessageManager
    @State private var showingNewMessage = false
    
    var groupedMessages: [(Contact, [Message])] {
        var grouped: [Contact: [Message]] = [:]
        
        for contact in messageManager.contacts {
            let messages = messageManager.getMessagesForContact(publicKey: contact.publicKey)
            if !messages.isEmpty {
                grouped[contact] = messages
            }
        }
        
        return grouped
            .sorted { $0.value.last?.timestamp ?? Date.distantPast > $1.value.last?.timestamp ?? Date.distantPast }
            .map { ($0.key, $0.value) }
    }
    
    var body: some View {
        List {
            if groupedMessages.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "bubble.left.and.bubble.right")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    
                    Text("No conversations yet")
                        .font(.title3)
                        .foregroundColor(.gray)
                    
                    Text("Start a conversation with a contact")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .listRowBackground(Color.clear)
            } else {
                ForEach(groupedMessages, id: \.0.id) { contact, messages in
                    NavigationLink(destination: ConversationView(contact: contact)) {
                        ConversationRow(contact: contact, lastMessage: messages.last)
                    }
                }
            }
        }
        .navigationTitle("Messages")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingNewMessage = true }) {
                    Image(systemName: "square.and.pencil")
                }
            }
        }
        .sheet(isPresented: $showingNewMessage) {
            NewMessageView()
        }
    }
}

struct ConversationRow: View {
    let contact: Contact
    let lastMessage: Message?
    @EnvironmentObject var messageManager: MessageManager
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            Circle()
                .fill(Color.blue.opacity(0.2))
                .frame(width: 50, height: 50)
                .overlay(
                    Text(contact.displayName.prefix(2).uppercased())
                        .font(.headline)
                        .foregroundColor(.blue)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(contact.displayName)
                        .font(.headline)
                    
                    Spacer()
                    
                    if let lastMessage = lastMessage {
                        Text(lastMessage.displayTime)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                HStack(spacing: 4) {
                    if contact.isOnline {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 8, height: 8)
                    }
                    
                    Text(contact.connectionStatus)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if let lastMessage = lastMessage {
                    Text(lastMessage.content)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct NewMessageView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var messageManager: MessageManager
    @State private var selectedContact: Contact?
    
    var body: some View {
        NavigationView {
            List(messageManager.contacts) { contact in
                Button(action: {
                    selectedContact = contact
                }) {
                    HStack {
                        Circle()
                            .fill(Color.blue.opacity(0.2))
                            .frame(width: 40, height: 40)
                            .overlay(
                                Text(contact.displayName.prefix(2).uppercased())
                                    .font(.subheadline)
                                    .foregroundColor(.blue)
                            )
                        
                        VStack(alignment: .leading) {
                            Text(contact.displayName)
                                .font(.headline)
                            Text(contact.shortPublicKey)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        if contact.isOnline {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 10, height: 10)
                        }
                    }
                }
            }
            .navigationTitle("New Message")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .onChange(of: selectedContact) { contact in
            if contact != nil {
                dismiss()
            }
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(MessageManager())
    }
}
