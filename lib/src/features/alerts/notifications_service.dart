import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationsService {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    // Timezone
    tz.initializeTimeZones();
    // En ausencia de setLocalLocation, Android usa la local del sistema
    // (Opcional: tz.setLocalLocation(tz.getLocation('America/Lima')));

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const init = InitializationSettings(android: androidInit);
    await _plugin.initialize(init);
    _initialized = true;
  }

  /// Android 13+: puede requerir permiso explícito para notificaciones.
  static Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true; // versiones previas no requieren
    final granted = await android.requestPermission();
    return granted ?? true;
  }

  /// Notificación inmediata (para pruebas)
  static Future<void> showNow({required int id, required String title, required String body}) async {
    await init();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'go_channel',
        'GO Recordatorios',
        channelDescription: 'Recordatorios de tareas y resúmenes',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );
    await _plugin.show(id, title, body, details);
  }

  /// Programa notificación en fecha/hora exacta (zona local)
  static Future<void> scheduleAt({
    required int id,
    required String title,
    required String body,
    required DateTime whenLocal,
  }) async {
    await init();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'go_channel',
        'GO Recordatorios',
        channelDescription: 'Recordatorios de tareas y resúmenes',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );
    final tzTime = tz.TZDateTime.from(whenLocal, tz.local);
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tzTime,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dateAndTime,
    );
  }

  static Future<void> cancel(int id) async {
    await _plugin.cancel(id);
  }

  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}