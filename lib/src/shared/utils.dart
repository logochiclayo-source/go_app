import 'package:intl/intl.dart';

String fmtDate(DateTime d) => DateFormat('dd/MM/yyyy').format(d);
String fmtDateTime(DateTime d) => DateFormat('dd/MM/yyyy HH:mm').format(d);

/// Etiqueta de estado de plazo: "Vence hoy" / "Faltan X día(s)" / "X día(s) vencido" / "Sin Plazo"
String etiquetaPlazo(DateTime? plazo, DateTime hoy) {
  if (plazo == null) return 'Sin Plazo';
  final p = DateTime(plazo.year, plazo.month, plazo.day);
  final h = DateTime(hoy.year, hoy.month, hoy.day);
  final delta = p.difference(h).inDays;
  if (delta == 0) return 'Vence hoy';
  if (delta > 0) return 'Faltan $delta día${delta == 1 ? '' : 's'}';
  final d = delta.abs();
  return '$d día${d == 1 ? '' : 's'} vencido';
}

/// Convierte un teléfono a formato E.164 peruano (agrega 51 si no está)
String normalizaTelefonoPeru(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return digits;
  return digits.startsWith('51') ? digits : '51$digits';
}

/// Parsea una hora "HH:mm" a (hour, minute). Si falla, retorna (9,0) = 09:00.
({int hour, int minute}) parseHora(String hhmm) {
  final m = RegExp(r'^([0-1]?\d|2[0-3]):([0-5]\d)$').firstMatch(hhmm.trim());
  if (m == null) return (hour: 9, minute: 0);
  return (hour: int.parse(m.group(1)!), minute: int.parse(m.group(2)!));
}