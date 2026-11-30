import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/plant.dart';
import '../widgets/watering_drop.dart';

/// Rappels d'arrosage : une notification à 9 h chaque jour où des plantes sont
/// à arroser (mêmes jours que le calendrier).
class WateringNotifications {
  static const _hour = 9;

  // iOS ne garde que 64 notifications en attente.
  static const _maxNotifications = 30;
  static const _maxDays = 365;
  static const _inactivityDays = 30;

  // Pas de notifications planifiées sur le web, Windows et Linux.
  static bool get _supported =>
      !kIsWeb &&
      switch (defaultTargetPlatform) {
        TargetPlatform.android ||
        TargetPlatform.iOS ||
        TargetPlatform.macOS => true,
        _ => false,
      };

  final _plugin = FlutterLocalNotificationsPlugin();
  late final Future<void> _ready = _init();
  Future<void> _pending = Future.value();

  Future<void> _init() async {
    tz.initializeTimeZones();
    final timezone = await FlutterTimezone.getLocalTimezone();
    try {
      tz.setLocalLocation(tz.getLocation(timezone.identifier));
    } on tz.LocationNotFoundException {
      // Fuseau inconnu : on reste en UTC, les instants calculés restent justes.
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(requestBadgePermission: false),
        macOS: DarwinInitializationSettings(requestBadgePermission: false),
      ),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  /// Remplace les rappels en attente par ceux calculés depuis [plants].
  void schedule(List<Plant> plants) {
    if (!_supported) return;
    // En série : deux replanifications ne doivent pas s'entremêler.
    _pending = _pending
        .then((_) => _schedule(plants))
        .catchError((Object e) => debugPrint('Rappels non planifiés : $e'));
  }

  Future<void> _schedule(List<Plant> plants) async {
    await _ready;
    await _plugin.cancelAllPendingNotifications();
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    var id = 0;
    for (var i = 0; i < _maxDays && id < _maxNotifications; i++) {
      final day = DateUtils.addDaysToDate(today, i);
      final time = DateTime(day.year, day.month, day.day, _hour);
      final names = [
        for (final plant in plants)
          if (plant.needsWateringOn(day)) plant.name,
      ];
      if (names.isEmpty || !time.isAfter(now)) continue;
      await _add(id++, time, 'Arrosage du jour', 'À arroser : ${_join(names)}');
    }
    // Relance si l'app n'est pas rouverte d'ici là (reportée à chaque ouverture).
    final day = DateUtils.addDaysToDate(today, _inactivityDays);
    if (plants.any((plant) => plant.daysUntilWatering(day) <= 0)) {
      await _add(
        id,
        DateTime(day.year, day.month, day.day, now.hour, now.minute),
        "N'oublie pas tes plantes",
        'Elles ont besoin de toi !',
      );
    }
  }

  Future<void> _add(int id, DateTime time, String title, String body) =>
      _plugin.zonedSchedule(
        id: id,
        scheduledDate: tz.TZDateTime.from(time, tz.local),
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'watering',
            "Rappels d'arrosage",
            channelDescription: 'Les jours où des plantes sont à arroser',
            importance: Importance.high,
            priority: Priority.high,
            color: rainBlue,
            styleInformation: BigTextStyleInformation(body),
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );

  /// « A, B et C ».
  static String _join(List<String> names) => names.length == 1
      ? names.single
      : '${names.sublist(0, names.length - 1).join(', ')} et ${names.last}';
}
