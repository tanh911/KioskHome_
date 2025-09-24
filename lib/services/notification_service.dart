import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// import 'package:timezone/data/latest.dart' as tz;
// import 'package:timezone/timezone.dart' as tz;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    // Khởi tạo timezone
    //tz.initializeTimeZones();

    // Yêu cầu quyền thông báo (Android 13+)
    // if (Platform.isAndroid) {
    //   final androidInfo = await DeviceInfoPlugin().androidInfo;
    //   if (androidInfo.version.sdkInt >= 33) {
    //     final status = await Permission.notification.status;
    //     if (status.isDenied || status.isRestricted) {
    //       final result = await Permission.notification.request();
    //       if (!result.isGranted) {
    //         print('⚠️ Quyền thông báo bị từ chối.');
    //         return;
    //       }
    //     }
    //   }
    // }
    //tz.setLocalLocation(tz.getLocation(localTimeZone)); // EU, Asia, US đều OK
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        print(
          '🔔 Notification tapped (foreground/background): ${response.payload}',
        );
      },
      //onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    print('✅ NotificationService initialized');
  }

  /// Thông báo sau 50 giây (dùng để test)
  // static Future<void> scheduleTestReminder() async {
  //   const androidDetails = AndroidNotificationDetails(
  //     'test_channel_id',
  //     'Thông báo Test',
  //     channelDescription: 'Thông báo test sau 50 giây',
  //     importance: Importance.max,
  //     priority: Priority.high,
  //   );

  //   const notificationDetails = NotificationDetails(android: androidDetails);

  //   final now = tz.TZDateTime.now(tz.local);
  //   final scheduledTime = now.add(const Duration(seconds: 50));

  //   print('🕒 Now: $now');
  //   print('📅 Scheduled for: $scheduledTime');

  //   await _notificationsPlugin.zonedSchedule(
  //     100, // ID đơn giản hơn để test
  //     '⏰ Test notification',
  //     'Thông báo test sau 50 giây',
  //     scheduledTime,
  //     notificationDetails,
  //     androidAllowWhileIdle: true,
  //     uiLocalNotificationDateInterpretation:
  //         UILocalNotificationDateInterpretation.absoluteTime,
  //     // KHÔNG nên set matchDateTimeComponents: null
  //   );
  // }

  /// Lịch nhắc nhở hàng ngày (ví dụ: 9:00 sáng)
  // static Future<void> scheduleDailyReminder({
  //   int hour = 9,
  //   int minute = 0,
  // }) async {
  //   const androidDetails = AndroidNotificationDetails(
  //     'daily_channel_id',
  //     'Thông báo hàng ngày',
  //     channelDescription: 'Nhắc nhở mỗi ngày',
  //     importance: Importance.max,
  //     priority: Priority.high,
  //   );

  //   const notificationDetails = NotificationDetails(android: androidDetails);

  //   final scheduledTime = _nextInstanceOfTime(hour, minute);

  //   print('📆 Daily reminder set for: $scheduledTime');

  //   await _notificationsPlugin.zonedSchedule(
  //     0,
  //     '📢 Nhắc nhở hôm nay!',
  //     'Hãy kiểm tra cửa hàng của bạn nhé.',
  //     scheduledTime,
  //     notificationDetails,
  //     androidAllowWhileIdle: true,
  //     uiLocalNotificationDateInterpretation:
  //         UILocalNotificationDateInterpretation.absoluteTime,
  //     matchDateTimeComponents: DateTimeComponents.time, // Lặp mỗi ngày
  //   );
  // }

  // /// Hàm hỗ trợ tạo thời điểm kế tiếp
  // static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
  //   final now = tz.TZDateTime.now(tz.local);
  //   var scheduled = tz.TZDateTime(
  //     tz.local,
  //     now.year,
  //     now.month,
  //     now.day,
  //     hour,
  //     minute,
  //   );
  //   if (scheduled.isBefore(now)) {
  //     scheduled = scheduled.add(const Duration(days: 1));
  //   }
  //   return scheduled;
  // }

  /// Gửi thông báo đơn giản ngay lập tức
  static Future<void> showNotification({
    required String title,
    required String body,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'your_channel_id',
      'Thông báo',
      channelDescription: 'Thông báo từ ứng dụng',
      importance: Importance.max,
      priority: Priority.high,
    );

    const platformDetails = NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(0, title, body, platformDetails);
  }
}

/// 🔄 Hàm callback cho thông báo nền (phải là top-level và có @pragma)
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse notificationResponse) {
  print(
    '🕵️ Notification tapped in background: ${notificationResponse.payload}',
  );
}
