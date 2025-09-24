import 'package:kioskhome/partApp/appBar.dart';
import 'package:flutter/material.dart' hide Notification;
import 'package:intl/intl.dart';
import 'package:kioskhome/repository/notification_repository.dart';
import 'package:kioskhome/models/notification.dart';

class NotificationScreen extends StatefulWidget {
  final void Function(Locale)? onLocaleChange;
  const NotificationScreen({super.key, this.onLocaleChange});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final NotificationRepository _notificationRepository =
      NotificationRepository();
  List<Notification> _notifications = [];
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      final notifications = await _notificationRepository.getNotifications();
      debugPrint('Loaded notifications count: ${notifications.length}');
      for (var n in notifications) {
        debugPrint('📩 ${n.title} | Read: ${n.isRead} | Time: ${n.timestamp}');
      }
      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Không thể tải thông báo: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Icon _getNotificationIcon(Notification notification) {
    if (notification.isRead) {
      // Icon khi đã đọc (màu xám)
      switch (notification.type) {
        case 'info':
          return const Icon(Icons.info_outline, color: Colors.grey);
        case 'warning':
          return const Icon(Icons.warning_amber_outlined, color: Colors.grey);
        case 'error':
          return const Icon(Icons.error_outline, color: Colors.grey);
        case 'promo':
          return const Icon(Icons.local_offer_outlined, color: Colors.grey);
        default:
          return const Icon(Icons.mail_outline, color: Colors.grey);
      }
    } else {
      // Icon khi chưa đọc (màu sắc tùy loại)
      switch (notification.type) {
        case 'info':
          return const Icon(Icons.info, color: Colors.blue);
        case 'warning':
          return const Icon(Icons.warning_amber, color: Colors.orange);
        case 'error':
          return const Icon(Icons.error, color: Colors.red);
        case 'promo':
          return const Icon(Icons.local_offer, color: Colors.green);
        default:
          return const Icon(Icons.mail, color: Colors.blue);
      }
    }
  }

  Future<void> _markAsRead(int id) async {
    try {
      await _notificationRepository.markNotificationAsRead(id);
      setState(() {
        _notifications = _notifications.map((n) {
          return n.id == id ? n.copyWith(isRead: true) : n;
        }).toList();
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể đánh dấu đã đọc: ${e.toString()}')),
      );
    }
  }

  Future<void> _deleteNotification(int id) async {
    try {
      await _notificationRepository.deleteNotification(id);
      setState(() {
        _notifications.removeWhere((n) => n.id == id);
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã xóa thông báo.')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể xóa thông báo: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MinimalAppBar(
        title: Text('Thông báo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all, color: Colors.white),
            onPressed: () async {
              await _notificationRepository.markAllAsRead();
              await _loadNotifications();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_errorMessage, textAlign: TextAlign.center),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: _loadNotifications,
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            )
          : _notifications.isEmpty
          ? const Center(
              child: Text(
                'Không có thông báo nào.',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Vuốt sang trái để xóa thông báo',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _notifications.length,
                    itemBuilder: (context, index) {
                      final notification = _notifications[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        elevation: 2,
                        color: notification.isRead
                            ? Colors.white
                            : Colors.blue.shade50,
                        child: Dismissible(
                          key: Key(notification.id.toString()),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            color: Colors.red,
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                            ),
                          ),
                          confirmDismiss: (direction) async {
                            return await showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text("Xác nhận xóa"),
                                content: const Text(
                                  "Bạn có chắc chắn muốn xóa thông báo này?",
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(false),
                                    child: const Text("Hủy"),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(true),
                                    child: const Text(
                                      "Xóa",
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                          onDismissed: (direction) {
                            if (notification.id != null) {
                              _deleteNotification(notification.id!);
                            }
                          },
                          child: ListTile(
                            leading: _getNotificationIcon(notification),
                            title: Text(
                              notification.title,
                              style: TextStyle(
                                fontWeight: notification.isRead
                                    ? FontWeight.normal
                                    : FontWeight.bold,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  notification.body,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: notification.isRead
                                        ? Colors.grey.shade700
                                        : Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  DateFormat(
                                    'dd/MM/yyyy HH:mm',
                                  ).format(notification.timestamp),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
