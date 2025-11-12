import SwiftUI

struct MessageBubble: View {
    let message: Message
    let isFromMe: Bool
    
    var body: some View {
        HStack {
            if isFromMe {
                Spacer()
            }
            
            VStack(alignment: isFromMe ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(isFromMe ? Color.blue : Color(.systemGray5))
                    .foregroundColor(isFromMe ? .white : .primary)
                    .cornerRadius(16)
                
                HStack(spacing: 4) {
                    Text(message.displayTime)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    // Transport indicator
                    switch message.transport {
                    case .bluetooth:
                        Image(systemName: "wave.3.right")
                            .font(.caption2)
                            .foregroundColor(.blue)
                    case .nostr:
                        Image(systemName: "globe")
                            .font(.caption2)
                            .foregroundColor(.purple)
                    case .both:
                        HStack(spacing: 2) {
                            Image(systemName: "wave.3.right")
                                .font(.caption2)
                                .foregroundColor(.blue)
                            Image(systemName: "globe")
                                .font(.caption2)
                                .foregroundColor(.purple)
                        }
                    }
                    
                    // Status indicator (for sent messages)
                    if isFromMe {
                        switch message.status {
                        case .sending:
                            Image(systemName: "clock")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        case .sent:
                            Image(systemName: "checkmark")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        case .delivered:
                            Image(systemName: "checkmark.circle")
                                .font(.caption2)
                                .foregroundColor(.blue)
                        case .failed:
                            Image(systemName: "exclamationmark.circle")
                                .font(.caption2)
                                .foregroundColor(.red)
                        }
                    }
                }
            }
            .frame(maxWidth: 280, alignment: isFromMe ? .trailing : .leading)
            
            if !isFromMe {
                Spacer()
            }
        }
    }
}

struct MessageBubble_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            MessageBubble(
                message: Message(
                    content: "Hello! This is a test message from me.",
                    senderPublicKey: "abc123",
                    receiverPublicKey: "def456",
                    signature: "sig123",
                    transport: .bluetooth
                ),
                isFromMe: true
            )
            
            MessageBubble(
                message: Message(
                    content: "Hi there! This is a response message.",
                    senderPublicKey: "def456",
                    receiverPublicKey: "abc123",
                    signature: "sig456",
                    transport: .nostr
                ),
                isFromMe: false
            )
            
            MessageBubble(
                message: Message(
                    content: "This message was sent via both transports!",
                    senderPublicKey: "abc123",
                    receiverPublicKey: "def456",
                    signature: "sig789",
                    transport: .both
                ),
                isFromMe: true
            )
        }
        .padding()
    }
}
