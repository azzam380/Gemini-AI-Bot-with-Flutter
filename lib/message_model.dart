// lib/message_model.dart

enum MessageSender { user, bot }

class Message {
  final String text;
  final MessageSender sender;
  final DateTime timestamp;

  Message(this.text, this.sender) : timestamp = DateTime.now();
}