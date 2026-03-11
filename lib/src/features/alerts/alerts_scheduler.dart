import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/utils.dart';
import '../../shared/constants.dart';
import '../tasks/task_service.dart';
import '../../data/models.dart';
import 'notifications_service.dart';

class AlertsScheduler {
  final TaskService svc;

  AlertsScheduler(this.svc);

  // IDs base
  static const _idPlazo = 1000;
  static const _idAlta = 1001;
  static const _idSeguimientoBase = 200000;

  // Keys (serán gestionadas en Ajustes en el Bloque 11)
  static const _kPlazoEnabled = 'alerts.deadline.enabled';
  static const _kPlazoHour = 'alerts.deadline.hour';          // "HH:mm"
  static const _kAltaEnabled = 'alerts.high.enabled';
  static const _kAltaHour = 'alerts.high.hour';
  static const _kSegEnabled = 'alerts.followup.enabled';
  static const _kSegHour = 'alerts.followup.hour';

  /// Reprograma **todas** las alertas diarias (Plazo/Alta) y limpia las de seguimiento.
  /// (Las de seguimiento se programan “on-demand” al guardar avances).
  Future<void> reprogramarDiarias() async {
    final p = await SharedPreferences.getInstance();

    // Solicita permiso si hace falta (Android 13+)
    await NotificationsService.requestPermission();

    final plazoOn = p.getBool(_kPlazoEnabled) ?? true;
    final altaOn = p.getBool(_kAltaEnabled) ?? true;
    final plazoH = p.getString(_kPlazoHour) ?? GoDefaults.horaPlazo;
    final altaH = p.getString(_kAltaHour) ?? GoDefaults.horaAlta;

    // Cancela previas
    await NotificationsService.cancel(_idPlazo);
    await NotificationsService.cancel(_idAlta);

    // Plazo
    if (plazoOn) {
      final (h, m) = parseHora(plazoH);
      final now = DateTime.now();
      final when = DateTime(now.year, now.month, now.day, h, m);
      // Si la hora ya pasó hoy, prográmalo para mañana
      final next = when.isAfter(now) ? when : when.add(const Duration(days: 1));

      // Conteo “Vencen hoy”
      final hoy = DateTime.now();
      final hoy0 = DateTime(hoy.year, hoy.month, hoy.day);
      final tareas = await svc.obtenerPendientes();
      int vencenHoy = 0;
      for (final t in tareas) {
        if (t.plazo == null) continue;
        final label = etiquetaPlazo(t.plazo, hoy0);
        if (label == 'Vence hoy') vencenHoy++;
      }

      await NotificationsService.scheduleAt(
        id: _idPlazo,
        title: 'GO — Vencen hoy',
        body: 'Tienes $vencenHoy tarea(s) que vencen hoy. Abre GO para ver el detalle.',
        whenLocal: next,
      );
    }

    // Alta
    if (altaOn) {
      final (h, m) = parseHora(altaH);
      final now = DateTime.now();
      final when = DateTime(now.year, now.month, now.day, h, m);
      final next = when.isAfter(now) ? when : when.add(const Duration(days: 1));

      final tareas = await svc.obtenerPendientes();
      final altas = tareas.where((t) => t.importancia == Importancia.alta).length;

      await NotificationsService.scheduleAt(
        id: _idAlta,
        title: 'GO — Alta prioridad',
        body: 'Tienes $altas pendiente(s) de prioridad ALTA.',
        whenLocal: next,
      );
    }
  }

  /// Programa o reprograma un recordatorio para **próximo seguimiento** de la tarea.
  /// Si follow-ups están desactivados, cancela el recordatorio (si existía).
  Future<void> programarSeguimientoDeTarea(Tarea t) async {
    final p = await SharedPreferences.getInstance();
    final segOn = p.getBool(_kSegEnabled) ?? false;
    final segHour = p.getString(_kSegHour) ?? GoDefaults.horaSeguimiento;

    final id = _idSeguimientoBase + t.id;
    // Limpia cualquiera anterior
    await NotificationsService.cancel(id);

    if (!segOn) return;
    if (t.proximoSeguimiento == null) return;

    final (h, m) = parseHora(segHour);
    final fecha = DateTime(t.proximoSeguimiento!.year, t.proximoSeguimiento!.month, t.proximoSeguimiento!.day, h, m);

    await NotificationsService.scheduleAt(
      id: id,
      title: 'GO — Seguimiento',
      body: 'Revisa la tarea: ${t.titulo}',
      whenLocal: fecha,
    );
  }
}