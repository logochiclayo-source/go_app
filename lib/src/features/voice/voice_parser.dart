import 'package:intl/intl.dart';
import '../../data/models.dart';

class VoiceParsed {
  final String? titulo;
  final String? responsable; // nombre o nombre corto (texto); luego haces match al Directorio
  final DateTime? plazo;
  final Importancia? importancia;
  final String? comentario;

  const VoiceParsed({
    this.titulo,
    this.responsable,
    this.plazo,
    this.importancia,
    this.comentario,
  });

  bool get isEmpty =>
      (titulo == null || titulo!.trim().isEmpty) &&
      (responsable == null || responsable!.trim().isEmpty) &&
      plazo == null && importancia == null &&
      (comentario == null || comentario!.trim().isEmpty);
}

class VoiceParser {
  /// Punto de entrada general. Intenta:
  /// 1) Formato estructurado (tarea:/responsable:/plazo:/importancia:/comentario:)
  /// 2) Modo rápido (partes separadas por '—' o ';' o ',')
  /// 3) Frase natural básica
  static VoiceParsed parse(String speech, {DateTime? now}) {
    final text = speech.trim();
    final base = now ?? DateTime.now();

    // 1) Estructurado
    final structured = _parseStructured(text, base);
    if (!structured.isEmpty) return structured;

    // 2) Rápido ("Mauricio — Lunas de vitrina — mañana — alta — comentario: ...")
    final quick = _parseQuick(text, base);
    if (!quick.isEmpty) return quick;

    // 3) Natural ("crear Lunas... para Mauricio con plazo mañana, alta, comentario ...")
    final natural = _parseNatural(text, base);
    if (!natural.isEmpty) return natural;

    // Nada detectado; intenta que todo sea título
    return VoiceParsed(titulo: text);
  }

  // -------------------------
  // Formato estructurado
  // -------------------------
  static VoiceParsed _parseStructured(String t, DateTime base) {
    // claves: tarea:, responsable:, plazo:, fecha:, importancia:, comentario:, avance:
    final reg = <String, RegExp>{
      'tarea': RegExp(r'(?:^|\b)(?:tarea|asunto|titulo)\s*[:\-]\s*(.+?)(?=(?:\bresponsable|\bplazo|\bfecha|\bimportancia|\bcomentario|\bavance|$))', caseSensitive: false, dotAll: true),
      'responsable': RegExp(r'(?:^|\b)responsable\s*[:\-]\s*([a-záéíóúñü .]+)', caseSensitive: false),
      'plazo': RegExp(r'(?:^|\b)(?:plazo|fecha)\s*[:\-]\s*([0-9a-záéíóúñü /\-de]+)', caseSensitive: false),
      'importancia': RegExp(r'(?:^|\b)importancia\s*[:\-]\s*(alta|media|baja)', caseSensitive: false),
      'comentario': RegExp(r'(?:^|\b)(?:comentario|avance)\s*[:\-]\s*(.+)$', caseSensitive: false),
    };

    final titulo = _matchGroup(reg['tarea'], t);
    final responsable = _matchGroup(reg['responsable'], t);
    final plazoStr = _matchGroup(reg['plazo'], t);
    final impStr = _matchGroup(reg['importancia'], t);
    final comentario = _matchGroup(reg['comentario'], t);

    return VoiceParsed(
      titulo: _clean(titulo),
      responsable: _clean(responsable),
      plazo: _parseDate(plazoStr, base),
      importancia: _parseImportancia(impStr),
      comentario: _clean(comentario),
    );
  }

  // -------------------------
  // Modo rápido: partes separadas por "—" o ";" o ","
  // Ej: "Mauricio — Lunas de vitrina — mañana — alta — comentario: llamar proveedor"
  // -------------------------
  static VoiceParsed _parseQuick(String t, DateTime base) {
    final parts = t.split(RegExp(r'\s*[—\-–;,\|]\s*')).where((s) => s.trim().isNotEmpty).toList();
    if (parts.length < 2) return const VoiceParsed();

    String? responsable;
    String? titulo;
    DateTime? plazo;
    Importancia? importancia;
    String? comentario;

    for (final p in parts) {
      final s = p.trim();

      // comentario: ...
      final cm = RegExp(r'^(?:comentario|nota|observacion)\s*[:\-]\s*(.+)$', caseSensitive: false).firstMatch(s);
      if (cm != null) {
        comentario = _clean(cm.group(1));
        continue;
      }

      // importancia
      final imp = _parseImportancia(s);
      if (imp != null) {
        importancia = imp;
        continue;
      }

      // fecha
      final d = _parseDate(s, base);
      if (d != null) {
        plazo = d;
        continue;
      }

      // Heurística: si no hemos asignado responsable, el primer token “corto” puede ser responsable
      if (responsable == null && s.split(' ').length <= 3) {
        responsable = s;
        continue;
      }

      // Lo demás: título (acumula, pero normalmente será 1 parte)
      if (titulo == null) titulo = s; else titulo = '$titulo $s';
    }

    return VoiceParsed(
      titulo: _clean(titulo),
      responsable: _clean(responsable),
      plazo: plazo,
      importancia: importancia,
      comentario: _clean(comentario),
    );
  }

  // -------------------------
  // Natural: "crear ... para Mauricio con plazo mañana, alta, comentario ..."
  // -------------------------
  static VoiceParsed _parseNatural(String t, DateTime base) {
    final texto = t.toLowerCase();

    // Responsable después de "para ..."
    String? resp = _matchGroup(RegExp(r'\bpara\s+([a-záéíóúñü .]+?)(?:\bcon\b|\bcon\s+plazo\b|\bplazo\b|,|\.|$)', caseSensitive: false), texto);
    // Título después de "crear / registrar / agregar ... (hasta 'para' o final)"
    String? titulo = _matchGroup(RegExp(r'\b(?:crear|registrar|agregar|añadir)\s+(.+?)(?:\s+para\b|$)', caseSensitive: false), texto);

    // Fecha / plazo
    DateTime? plazo = _parseDate(texto, base);

    // Importancia
    final imp = _parseImportancia(texto);

    // Comentario después de "comentario:" o "nota:"
    final comentario = _matchGroup(RegExp(r'\b(?:comentario|nota|observacion)\s*[:\-]\s*(.+)$', caseSensitive: false), t);

    return VoiceParsed(
      titulo: _clean(titulo),
      responsable: _clean(resp),
      plazo: plazo,
      importancia: imp,
      comentario: _clean(comentario),
    );
  }

  // =========================
  // Utilidades parsing
  // =========================
  static String? _matchGroup(RegExp? r, String t) {
    if (r == null) return null;
    final m = r.firstMatch(t);
    return m == null ? null : m.group(1);
  }

  static String? _clean(String? s) {
    if (s == null) return null;
    final x = s.trim();
    if (x.isEmpty) return null;
    // quita comillas exteriores
    return x.replaceAll(RegExp(r'^[\"“”]|[\"“”]$'), '');
  }

  static Importancia? _parseImportancia(String? s) {
    if (s == null) return null;
    final x = s.trim().toLowerCase();
    if (RegExp(r'\balta\b').hasMatch(x)) return Importancia.alta;
    if (RegExp(r'\bmedia\b').hasMatch(x)) return Importancia.media;
    if (RegExp(r'\bbaja\b').hasMatch(x)) return Importancia.baja;
    return null;
  }

  static DateTime? _parseDate(String? s, DateTime base) {
    if (s == null) return null;
    final x0 = s.trim().toLowerCase();
    if (x0.isEmpty) return null;

    // Palabras clave
    if (RegExp(r'\bhoy\b').hasMatch(x0)) {
      return DateTime(base.year, base.month, base.day);
    }
    if (RegExp(r'\bmañana\b').hasMatch(x0)) {
      final d = base.add(const Duration(days: 1));
      return DateTime(d.year, d.month, d.day);
    }
    if (RegExp(r'\bpasado\s+mañana\b').hasMatch(x0)) {
      final d = base.add(const Duration(days: 2));
      return DateTime(d.year, d.month, d.day);
    }

    // "en X días"
    final enXd = RegExp(r'\ben\s+(\d+)\s+d[ií]as?\b').firstMatch(x0);
    if (enXd != null) {
      final add = int.parse(enXd.group(1)!);
      final d = base.add(Duration(days: add));
      return DateTime(d.year, d.month, d.day);
    }

    // "próximo lunes/martes/..."
    final proximo = RegExp(r'\bpr[oó]xim[oa]\s+(lunes|martes|mi[eé]rcoles|jueves|viernes|s[aá]bado|sabado|domingo)\b').firstMatch(x0);
    if (proximo != null) {
      final wd = _weekdayFromEs(proximo.group(1)!);
      return _nextWeekday(base, wd);
    }

    // dd/mm/aaaa o dd-mm-aaaa
    final dmy = RegExp(r'(\d{1,2})[\/\-](\d{1,2})[\/\-](\d{2,4})').firstMatch(x0);
    if (dmy != null) {
      final d = int.parse(dmy.group(1)!);
      final m = int.parse(dmy.group(2)!);
      final yRaw = int.parse(dmy.group(3)!);
      final y = yRaw < 100 ? 2000 + yRaw : yRaw;
      return _safeDate(y, m, d);
    }

    // "15 de marzo (de 2026)"
    final meses = {
      'enero': 1, 'febrero': 2, 'marzo': 3, 'abril': 4, 'mayo': 5, 'junio': 6,
      'julio': 7, 'agosto': 8, 'septiembre': 9, 'setiembre': 9, 'octubre': 10,
      'noviembre': 11, 'diciembre': 12
    };
    final dDeMes = RegExp(r'(\d{1,2})\s+de\s+([a-záéíóúñü]+)(?:\s+de\s+(\d{4}))?').firstMatch(x0);
    if (dDeMes != null) {
      final d = int.parse(dDeMes.group(1)!);
      final mesStr = dDeMes.group(2)!.toLowerCase();
      final m = meses[mesStr];
      final y = dDeMes.group(3) != null ? int.parse(dDeMes.group(3)!) : base.year;
      if (m != null) return _safeDate(y, m, d);
    }

    return null;
  }

  static int _weekdayFromEs(String day) {
    final d = day.toLowerCase();
    if (d.contains('lunes')) return DateTime.monday;
    if (d.contains('martes')) return DateTime.tuesday;
    if (d.contains('mié') || d.contains('mier')) return DateTime.wednesday;
    if (d.contains('jueves')) return DateTime.thursday;
    if (d.contains('viernes')) return DateTime.friday;
    if (d.contains('sáb') || d.contains('sab')) return DateTime.saturday;
    return DateTime.sunday;
  }

  /// Próximo *wd* (no hoy). Si hoy ya es *wd*, devuelve el siguiente.
  static DateTime _nextWeekday(DateTime from, int wd) {
    var d = DateTime(from.year, from.month, from.day).add(const Duration(days: 1));
    while (d.weekday != wd) {
      d = d.add(const Duration(days: 1));
    }
    return d;
  }

  static DateTime _safeDate(int y, int m, int d) {
    try {
      return DateTime(y, m, d);
    } catch (_) {
      // Si la fecha no existe (p.ej. 31/02), intenta el último día válido del mes
      final last = DateTime(y, m + 1, 0).day;
      return DateTime(y, m, d.clamp(1, last));
    }
  }
}