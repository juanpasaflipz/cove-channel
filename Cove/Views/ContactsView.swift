import SwiftUI

struct ContactsView: View {
    @EnvironmentObject var messageManager: MessageManager
    @State private var showingAddContact = false
    @State private var searchText = ""
    
    var filteredContacts: [Contact] {
        if searchText.isEmpty {
            return messageManager.contacts.sorted { $0.displayName < $1.displayName }
        } else {
            return messageManager.contacts.filter {
                $0.displayName.localizedCaseInsensitiveContains(searchText) ||
                $0.publicKey.localizedCaseInsensitiveContains(searchText)
            }.sorted { $0.displayName < $1.displayName }
        }
    }
    
    var onlineContacts: [Contact] {
        filteredContacts.filter { $0.isOnline }
    }
    
    var offlineContacts: [Contact] {
        filteredContacts.filter { !$0.isOnline }
    }
    
    var body: some View {
        List {
            if !onlineContacts.isEmpty {
                Section("Online (\(onlineContacts.count))") {
                    ForEach(onlineContacts) { contact in
                        NavigationLink(destination: ContactDetailView(contact: contact)) {
                            ContactRow(contact: contact)
                        }
                    }
                }
            }
            
            if !offlineContacts.isEmpty {
                Section("Offline (\(offlineContacts.count))") {
                    ForEach(offlineContacts) { contact in
                        NavigationLink(destination: ContactDetailView(contact: contact)) {
                            ContactRow(contact: contact)
                        }
                    }
                }
            }
            
            if filteredContacts.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "person.2.slash")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    
                    Text(searchText.isEmpty ? "No contacts yet" : "No matching contacts")
                        .font(.title3)
                        .foregroundColor(.gray)
                    
                    if searchText.isEmpty {
                        Text("Add a contact to get started")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .listRowBackground(Color.clear)
            }
        }
        .navigationTitle("Contacts")
        .searchable(text: $searchText, prompt: "Search contacts")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingAddContact = true }) {
                    Image(systemName: "person.badge.plus")
                }
            }
        }
        .sheet(isPresented: $showingAddContact) {
            AddContactView()
        }
    }
}

struct ContactRow: View {
    let contact: Contact
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            Circle()
                .fill(contact.isOnline ? Color.green.opacity(0.2) : Color.gray.opacity(0.2))
                .frame(width: 50, height: 50)
                .overlay(
                    Text(contact.displayName.prefix(2).uppercased())
                        .font(.headline)
                        .foregroundColor(contact.isOnline ? .green : .gray)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(contact.displayName)
                    .font(.headline)
                
                Text(contact.shortPublicKey)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(contact.connectionStatus)
                    .font(.caption)
                    .foregroundColor(contact.isOnline ? .green : .secondary)
            }
            
            Spacer()
            
            if contact.isOnline {
                Circle()
                    .fill(Color.green)
                    .frame(width: 10, height: 10)
            }
        }
        .padding(.vertical, 4)
    }
}

struct ContactDetailView: View {
    let contact: Contact
    @EnvironmentObject var messageManager: MessageManager
    @State private var editingName = false
    @State private var newName = ""
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        List {
            Section("Information") {
                if editingName {
                    HStack {
                        TextField("Display Name", text: $newName)
                            .textFieldStyle(.roundedBorder)
                        
                        Button("Save") {
                            messageManager.updateContactName(publicKey: contact.publicKey, newName: newName)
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
                        Text(contact.displayName)
                        Button(action: {
                            newName = contact.displayName
                            editingName = true
                        }) {
                            Image(systemName: "pencil")
                                .foregroundColor(.blue)
                        }
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Public Key")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(contact.publicKey)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                }
                
                HStack {
                    Text("Status")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(contact.connectionStatus)
                        .foregroundColor(contact.isOnline ? .green : .secondary)
                }
                
                if let lastSeen = contact.lastSeen {
                    HStack {
                        Text("Last Seen")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(lastSeen, style: .relative)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Section {
                NavigationLink(destination: ConversationView(contact: contact)) {
                    Label("Send Message", systemImage: "message.fill")
                }
            }
        }
        .navigationTitle(contact.displayName)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AddContactView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var messageManager: MessageManager
    @State private var publicKey = ""
    @State private var displayName = ""
    @State private var showError = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section("Contact Information") {
                    TextField("Display Name", text: $displayName)
                    
                    TextField("Public Key (hex)", text: $publicKey)
                        .font(.system(.body, design: .monospaced))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                
                Section {
                    Text("Enter the public key of the person you want to add. You can find this in their settings.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if showError {
                    Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Add Contact")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        addContact()
                    }
                    .disabled(publicKey.isEmpty)
                }
            }
        }
    }
    
    private func addContact() {
        let trimmedKey = publicKey.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Basic validation
        guard !trimmedKey.isEmpty else {
            showError = true
            errorMessage = "Public key cannot be empty"
            return
        }
        
        // Check if contact already exists
        if messageManager.contacts.contains(where: { $0.publicKey == trimmedKey }) {
            showError = true
            errorMessage = "Contact already exists"
            return
        }
        
        // Add contact
        let name = displayName.isEmpty ? "User \(trimmedKey.prefix(8))" : displayName
        messageManager.addContact(publicKey: trimmedKey, displayName: name)
        
        dismiss()
    }
}

struct ContactsView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            ContactsView()
                .environmentObject(MessageManager())
        }
    }
}
