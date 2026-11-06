class MessageItem {
  final String id;
  final String text;
  final DateTime timestamp;
  final bool isSpoken;
  final bool isFavorite;

  const MessageItem({
    required this.id,
    required this.text,
    required this.timestamp,
    this.isSpoken = false,
    this.isFavorite = false,
  });

  MessageItem copyWith({
    String? id,
    String? text,
    DateTime? timestamp,
    bool? isSpoken,
    bool? isFavorite,
  }) {
    return MessageItem(
      id: id ?? this.id,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      isSpoken: isSpoken ?? this.isSpoken,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
