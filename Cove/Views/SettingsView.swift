import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var messageManager: MessageManager
    @State private var editingName = false
    @State private var newName = ""
    @State private var showingClearDataAlert = false
    @State private var customRelays = ""
    
    var body: some View {
        List {
            // Identity Section
            Section("Your Identity") {
                if let identity = messageManager.identity {
                    if editingName {
                        HStack {
                            TextField("Display Name", text: $newName)
                                .textFieldStyle(.roundedBorder)
                            
                            Button("Save") {
                                messageManager.updateDisplayName(newName)
                                editingName = false
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(newName.isEmpty)
                        }
                    } else {
                        HStack {
                            Text("Name")
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(identity.displayName)
                            Button(action: {
                                newName = identity.displayName
                                editingName = true
                            }) {
                                Image(systemName: "pencil")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Your Public Key")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(identity.publicKey)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                    }
                    
                    HStack {
                        Text("Share with others to receive messages")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                        Button(action: {
                            UIPasteboard.general.string = identity.publicKey
                        }) {
                            Label("Copy", systemImage: "doc.on.doc")
                                .font(.caption)
                        }
                    }
                }
            }
            
            // Transport Settings
            Section("Network Transports") {
                HStack {
                    Label("Bluetooth Mesh", systemImage: "wave.3.right")
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { messageManager.isBluetoothEnabled },
                        set: { enabled in
                            if enabled {
                                messageManager.startBluetooth()
                            } else {
                                messageManager.stopBluetooth()
                            }
                        }
                    ))
                }
                
                HStack {
                    Label("Nostr Protocol", systemImage: "globe")
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { messageManager.isNostrEnabled },
                        set: { enabled in
                            if enabled {
                                messageManager.startNostr()
                            } else {
                                messageManager.stopNostr()
                            }
                        }
                    ))
                }
            }
            
            // Nostr Relays
            Section {
                Text("Default relays: relay.damus.io, relay.nostr.band, nos.lol")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } header: {
                Text("Nostr Relays")
            }
            
            // Statistics
            Section("Statistics") {
                HStack {
                    Text("Total Messages")
                    Spacer()
                    Text("\(messageManager.messages.count)")
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Total Contacts")
                    Spacer()
                    Text("\(messageManager.contacts.count)")
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Bluetooth Peers")
                    Spacer()
                    Text("\(messageManager.isBluetoothEnabled ? "Connected" : "Disabled")")
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Nostr Status")
                    Spacer()
                    Text("\(messageManager.isNostrEnabled ? "Connected" : "Disabled")")
                        .foregroundColor(.secondary)
                }
            }
            
            // About
            Section("About") {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("1.0.0")
                        .foregroundColor(.secondary)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Cove")
                        .font(.headline)
                    
                    Text("Your private channel, everywhere. A decentralized peer-to-peer messaging app with dual transport: Bluetooth mesh for local communication and Nostr protocol for global reach.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("cove.channel")
                        .font(.caption)
                        .foregroundColor(.blue)
                        .padding(.top, 4)
                    
                    Text("Features:")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .padding(.top, 4)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• No phone numbers or accounts")
                        Text("• No central servers")
                        Text("• Cryptographically signed messages")
                        Text("• Offline Bluetooth mesh networking")
                        Text("• Global Nostr protocol integration")
                        Text("• End-to-end encrypted communication")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
            }
            
            // Danger Zone
            Section {
                Button(role: .destructive, action: {
                    showingClearDataAlert = true
                }) {
                    Label("Clear All Data", systemImage: "trash")
                }
            } header: {
                Text("Danger Zone")
            } footer: {
                Text("This will delete all messages and contacts. Your identity will be preserved.")
                    .font(.caption)
            }
        }
        .navigationTitle("Settings")
        .alert("Clear All Data?", isPresented: $showingClearDataAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Clear", role: .destructive) {
                messageManager.clearMessages()
            }
        } message: {
            Text("This will permanently delete all messages. This action cannot be undone.")
        }
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            SettingsView()
                .environmentObject(MessageManager())
        }
    }
}
