import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../../data/models.dart';
import '../../shared/utils.dart';
import '../tasks/task_service.dart';

class WhatsAppTemplateManager {
  // Keys
  static const _kTpl = 'wa.tpl';
  static const _kAddAlta = 'wa.add.alta';
  static const _kAddPct = 'wa.add.pct';
  static const _kAddComm = 'wa.add.comm';
  static const _kOrderImp = 'wa.order.imp';

  // Valores por defecto
  static const String _defaultTemplate = '''
Hola {Nombre}, tienes {TotalPendientes} tarea(s) pendientes.
Resumen: {ConPlazo} con plazo / {SinPlazo} sin plazo.

{Listado}

Por favor, confirma recepción y tu avance. Gracias.
''';

  bool incluirEtiquetaAlta = false;
  bool incluirPorcentaje = false;
  bool incluirComentario = false;
  bool ordenarPorImportancia = true;
  String template = _defaultTemplate;

  static Future<WhatsAppTemplateManager> load() async {
    final p = await SharedPreferences.getInstance();
    final t = WhatsAppTemplateManager();
    t.template = p.getString(_kTpl) ?? _defaultTemplate;
    t.incluirEtiquetaAlta = p.getBool(_kAddAlta) ?? false;
    t.incluirPorcentaje = p.getBool(_kAddPct) ?? false;
    t.incluirComentario = p.getBool(_kAddComm) ?? false;
    t.ordenarPorImportancia = p.getBool(_kOrderImp) ?? true;
    return t;
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kTpl, template);
    await p.setBool(_kAddAlta, incluirEtiquetaAlta);
    await p.setBool(_kAddPct, incluirPorcentaje);
    await p.setBool(_kAddComm, incluirComentario);
    await p.setBool(_kOrderImp, ordenarPorImportancia);
  }

  /// Construye el mensaje para un RESPONSABLE (por id) con sus **pendientes**.
  /// Usa TaskService para traer datos y armar {Listado}.
  Future<String> buildForResponsable({
    required int responsableId,
    required TaskService svc,
  }) async {
    // Datos base
    final nombre = await svc.nombreCortoResponsable(responsableId);
    final tareas = (await svc.obtenerPendientes()).where((t) => t.responsableId == responsableId).toList();

    // División con/sin plazo
    final conPlazo = tareas.where((t) => t.plazo != null).toList();
    final sinPlazo = tareas.where((t) => t.plazo == null).toList();

    // Orden
    if (ordenarPorImportancia) {
      int impRank(Importancia? i) =>
          i == Importancia.alta ? 0 : i == Importancia.media ? 1 : i == Importancia.baja ? 2 : 3;
      conPlazo.sort((a, b) {
        final ri = impRank(a.importancia).compareTo(impRank(b.importancia));
        if (ri != 0) return ri;
        return a.plazo!.compareTo(b.plazo!);
      });
      sinPlazo.sort((a, b) => impRank(a.importancia).compareTo(impRank(b.importancia)));
    } else {
      conPlazo.sort((a, b) => a.plazo!.compareTo(b.plazo!));
    }

    final hoy = DateTime.now();
    final buf = StringBuffer();

    // {Listado}
    for (final t in conPlazo) {
      final imp = t.importancia;
      final etiquetaAlta = (incluirEtiquetaAlta && imp == Importancia.alta) ? '[ALTA] ' : '';
      final sPlazo = ' — Plazo: ${DateFormat('dd/MM/yyyy').format(t.plazo!)} — ${etiquetaPlazo(t.plazo, hoy)}';

      // Extra: % avance y último comentario
      String extra = '';
      if (incluirPorcentaje && t.avancePorcentaje != null) {
        extra += ' — Avance: ${t.avancePorcentaje}%';
      }
      if (incluirComentario) {
        // Busca último avance (si existe)
        // Nota: para no acoplar, pedimos solo el más reciente
        final avs = await svc.listarAvances(t.id);
        if (avs.isNotEmpty) {
          final ult = avs.first;
          if (ult.comentario.trim().isNotEmpty) {
            extra += ' — “${ult.comentario.trim()}”';
          }
        }
      }

      buf.writeln('* $etiquetaAlta${t.titulo}$sPlazo$extra');
    }

    for (final t in sinPlazo) {
      final imp = t.importancia;
      final etiquetaAlta = (incluirEtiquetaAlta && imp == Importancia.alta) ? '[ALTA] ' : '';
      String extra = '';
      if (incluirPorcentaje && t.avancePorcentaje != null) {
        extra += ' — Avance: ${t.avancePorcentaje}%';
      }
      if (incluirComentario) {
        final avs = await svc.listarAvances(t.id);
        if (avs.isNotEmpty) {
          final ult = avs.first;
          if (ult.comentario.trim().isNotEmpty) {
            extra += ' — “${ult.comentario.trim()}”';
          }
        }
      }
      buf.writeln('* $etiquetaAlta${t.titulo}$extra');
    }

    // Sustitución de tokens
    String out = template;
    out = out.replaceAll('{Nombre}', nombre);
    out = out.replaceAll('{TotalPendientes}', '${tareas.length}');
    out = out.replaceAll('{ConPlazo}', '${conPlazo.length}');
    out = out.replaceAll('{SinPlazo}', '${sinPlazo.length}');
    out = out.replaceAll('{Listado}', buf.toString().trimRight());
    return out.trim();
  }
}