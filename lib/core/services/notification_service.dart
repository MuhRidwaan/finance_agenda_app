import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../features/agendas/data/agenda_model.dart';

class LocalNotificationService {
  LocalNotificationService() {
    _init();
  }

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  Future<void> _init() async {
    if (_isInitialized) return;

    tz.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(initSettings);

    // Request notification permission for Android 13+ (API level 33+)
    final androidImplementation = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImplementation != null) {
      await androidImplementation.requestNotificationsPermission();
    }

    _isInitialized = true;
  }

  /// Menampilkan pop-up notifikasi sistem Android secara langsung.
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    await _init();

    const androidDetails = AndroidNotificationDetails(
      'finance_agenda_channel',
      'Finance Agenda Notifications',
      channelDescription: 'Notifikasi undangan dan aktivitas agenda',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
      icon: '@mipmap/ic_launcher',
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    await _plugin.show(
      id,
      title,
      body,
      notificationDetails,
    );
  }

  /// Penjadwalan Pengingat Otomatis (Reminder) untuk Agenda:
  /// 1. H-1 Hari (24 Jam sebelum acara)
  /// 2. 2 Jam sebelum acara
  /// 3. 1 Jam sebelum acara
  Future<void> scheduleAgendaReminders(Agenda agenda) async {
    await _init();

    // Agenda tanpa jadwal tidak perlu reminder
    if (agenda.startDate == null) return;

    final now = DateTime.now();
    final startTime = agenda.startDate!; // non-null dari sini ke bawah

    // Jika acara sudah lewat, tidak perlu dijadwalkan
    if (startTime.isBefore(now)) return;

    final baseId = agenda.id.hashCode.abs();
    final timeFormat = DateFormat('HH:mm').format(startTime);

    const androidDetails = AndroidNotificationDetails(
      'agenda_reminder_channel',
      'Pengingat Jadwal Agenda',
      channelDescription:
          'Pengingat otomatis H-1, 2 jam, dan 1 jam sebelum acara dimulai',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
      icon: '@mipmap/ic_launcher',
    );
    const notificationDetails = NotificationDetails(android: androidDetails);

    // 1. H-1 Hari (24 Jam Sebelum Acara)
    final hMinus1Time = startTime.subtract(const Duration(days: 1));
    if (hMinus1Time.isAfter(now)) {
      await _scheduleZonedNotification(
        id: baseId + 1,
        title: '🗓️ Pengingat Besok: ${agenda.title}',
        body:
            'Acara "${agenda.title}" akan berlangsung besok pada jam $timeFormat WIB.',
        scheduledDate: hMinus1Time,
        notificationDetails: notificationDetails,
      );
    }

    // 2. 2 Jam Sebelum Acara
    final twoHoursBefore = startTime.subtract(const Duration(hours: 2));
    if (twoHoursBefore.isAfter(now)) {
      await _scheduleZonedNotification(
        id: baseId + 2,
        title: '⏰ 2 Jam Lagi: ${agenda.title}',
        body:
            'Acara "${agenda.title}" akan dimulai 2 jam lagi (jam $timeFormat WIB).',
        scheduledDate: twoHoursBefore,
        notificationDetails: notificationDetails,
      );
    }

    // 3. 1 Jam Sebelum Acara
    final oneHourBefore = startTime.subtract(const Duration(hours: 1));
    if (oneHourBefore.isAfter(now)) {
      await _scheduleZonedNotification(
        id: baseId + 3,
        title: '⚡ 1 Jam Lagi: ${agenda.title}',
        body: 'Acara "${agenda.title}" akan segera dimulai 1 jam lagi!',
        scheduledDate: oneHourBefore,
        notificationDetails: notificationDetails,
      );
    }
  }

  Future<void> _scheduleZonedNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    required NotificationDetails notificationDetails,
  }) async {
    try {
      final tzDateTime = tz.TZDateTime.from(scheduledDate, tz.local);
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tzDateTime,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {
      try {
        final tzDateTime = tz.TZDateTime.from(scheduledDate, tz.local);
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          tzDateTime,
          notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexact,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (_) {}
    }
  }

  /// Menghapus semua penjadwalan reminder untuk agenda tertentu
  Future<void> cancelAgendaReminders(String agendaId) async {
    await _init();
    final baseId = agendaId.hashCode.abs();
    await _plugin.cancel(baseId + 1);
    await _plugin.cancel(baseId + 2);
    await _plugin.cancel(baseId + 3);
  }
}

final localNotificationServiceProvider =
    Provider<LocalNotificationService>((ref) {
  return LocalNotificationService();
});
