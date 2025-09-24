import 'package:flutter/foundation.dart'; // For debugPrint if needed

class Notification {
  final int? id; // Null when creating a new notification, will be set by DB
  final String title;
  final String body;
  final DateTime timestamp;
  final String type;
  final bool isRead;

  Notification({
    this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    required this.type,
    this.isRead = false, // Default to unread
  });

  // Convert a Notification object into a Map for SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'timestamp': timestamp.millisecondsSinceEpoch, // Store as Unix timestamp
      'type': type,
      'isRead': isRead ? 1 : 0, // SQLite stores booleans as 0 or 1
    };
  }

  // Create a Notification object from a Map (read from SQLite)
  factory Notification.fromMap(Map<String, dynamic> map) {
    return Notification(
      id: map['id'] as int?,
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        int.parse(map['timestamp'].toString()), // 👈 fix lỗi ở đây
      ),
      type: map['type'] as String? ?? 'info', // info, warning, error, promo
      isRead: (map['isRead'] as int) == 1,
    );
  }

  // Helper method to create a copy of the notification with updated values
  Notification copyWith({
    int? id,
    String? title,
    String? body,
    DateTime? timestamp,
    String? type,
    bool? isRead,
  }) {
    return Notification(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      isRead: isRead ?? this.isRead,
    );
  }
}
