import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'format.dart';
import 'models.dart';

/// Notifikasi pengingat imunisasi lokal (H-1 jadwal, jam 09.00 waktu perangkat).
class AppNotifications {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Fallback zona waktu Indonesia barat bila nama zona perangkat tidak terbaca.
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  static Future<bool> requestPermission() async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  /// Ganti seluruh jadwal pengingat dengan jadwal imunisasi yang belum selesai.
  static Future<void> scheduleAll(List<Immunization> items) async {
    await init();
    await _plugin.cancelAll();
    final now = tz.TZDateTime.now(tz.local);
    var id = 1000;
    final androidDetails = const AndroidNotificationDetails(
      'immunization_reminders',
      'Pengingat Imunisasi',
      channelDescription: 'Pengingat jadwal imunisasi bayi',
      importance: Importance.high,
      priority: Priority.high,
    );
    for (final item in items) {
      if (item.isDone) continue;
      final due = parseIso(item.dueDate);
      final notifyDay = dateOnly(due).subtract(const Duration(days: 1));
      final when = tz.TZDateTime(tz.local, notifyDay.year, notifyDay.month, notifyDay.day, 9);
      if (!when.isAfter(now)) continue;
      await _plugin.zonedSchedule(
        id: id++,
        title: 'Pengingat imunisasi',
        body: '${item.name} dijadwalkan besok, ${fmtDate(due)}. Konsultasikan dengan bidan/dokter.',
        scheduledDate: when,
        notificationDetails: NotificationDetails(android: androidDetails),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  static Future<void> cancelAll() async {
    if (!_ready) return;
    await _plugin.cancelAll();
  }
}
