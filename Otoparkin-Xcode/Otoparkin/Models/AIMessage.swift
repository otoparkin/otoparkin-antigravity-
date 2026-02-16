import Foundation

struct AIMessage: Identifiable, Equatable {
    let id: UUID
    let text: String
    let sender: MessageSender
    let timestamp: Date
    
    init(id: UUID = UUID(), text: String, sender: MessageSender, timestamp: Date = Date()) {
        self.id = id
        self.text = text
        self.sender = sender
        self.timestamp = timestamp
    }
}

enum MessageSender: Equatable {
    case user
    case ai
}
