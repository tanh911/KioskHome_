import 'dart:async';
import 'package:kioskhome/models/notification.dart';
import 'package:kioskhome/services/db_helper.dart';
import 'package:sqflite/sqflite.dart';

class NotificationRepository {
  final DBHelper _databaseHelper = DBHelper();

  final StreamController<int> _unreadCountController =
      StreamController<int>.broadcast();

  Stream<int> get unreadCountStream => _unreadCountController.stream;

  /// Thêm thông báo (bình thường)
  Future<void> addNotification(Notification notification) async {
    final db = await _databaseHelper.database;
    await addNotificationWithDb(db, notification);
    await refreshUnreadCount();
  }

  /// Thêm thông báo với database executor (dùng được trong transaction)
  Future<void> addNotificationWithDb(
    DatabaseExecutor db,
    Notification notification,
  ) async {
    try {
      await db.insert(DBHelper.tableNotifications, notification.toMap());
    } catch (e) {
      print('Error adding notification with DB: $e');
    }
  }

  Future<List<Notification>> getNotifications() async {
    try {
      return await _databaseHelper.getAllNotifications();
    } catch (e) {
      print('Error fetching notifications: $e');
      return [];
    }
  }

  Future<void> markNotificationAsRead(int id) async {
    try {
      await _databaseHelper.updateNotificationReadStatus(id, true);
      await refreshUnreadCount();
    } catch (e) {
      print('Error marking notification as read: $e');
    }
  }

  Future<void> markAllAsRead() async {
    try {
      final db = await _databaseHelper.database;
      await db.update(DBHelper.tableNotifications, {
        DBHelper.columnNotificationIsRead: 1,
      });
      await refreshUnreadCount();
    } catch (e) {
      print('Error marking all as read: $e');
    }
  }

  Future<void> deleteNotification(int id) async {
    try {
      await _databaseHelper.deleteNotification(id);
      await refreshUnreadCount();
    } catch (e) {
      print('Error deleting notification: $e');
    }
  }

  Future<int> getUnreadNotificationCount() async {
    try {
      final db = await _databaseHelper.database;
      final result = await db.rawQuery(
        'SELECT COUNT(*) FROM ${DBHelper.tableNotifications} WHERE ${DBHelper.columnNotificationIsRead} = 0',
      );
      return Sqflite.firstIntValue(result) ?? 0;
    } catch (e) {
      print('Error getting unread count: $e');
      return 0;
    }
  }

  Future<void> refreshUnreadCount() async {
    int count = await getUnreadNotificationCount();
    _unreadCountController.add(count);
  }

  void dispose() {
    _unreadCountController.close();
  }
}
