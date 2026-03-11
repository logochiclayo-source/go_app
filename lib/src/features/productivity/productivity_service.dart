import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models.dart';
import '../tasks/task_service.dart';

class ProductivityRow {
  final int responsableId;
  final String responsableNombre;
  final double bap;      // Base asignada ponderada
  final double ecp;      // Equivalente completado ponderado
  final double productividad; // %
  final int cerradas;
  final int pendientes;
  final double aTiempo;  // % (si se calcula)
  final double throughput; // cerradas ponderadas / período (simple, aquí: cantidad cerradas)
  ProductivityRow({
    required this.responsableId,
    required this.responsableNombre,
    required this.bap,
    required this.ecp,
    required this.productividad,
    required this.cerradas,
    required this.pendientes,
    required this.aTiempo,
    required this.throughput,
  });
}

class ProductivityService {
  final TaskService svc;
  ProductivityService(this.svc);

  // Ajustes (persistidos en SettingsMetrics)
  static const _kPesoAlta = 'metrics.weight.alta';
  static const _kPesoMedia = 'metrics.weight.media';
  static const _kPesoBaja = 'metrics.weight.baja';
  static const _kBase = 'metrics.base'; // 'asignadas' | 'en_curso' | 'cerradas'
  static const _kAvanceParcial = 'metrics.partial.enabled';
  static const _kSinPlazoEnTiempo = 'metrics.splazo.atiempo';

  Future<_MetricsCfg> _loadCfg() async {
    final p = await SharedPreferences.getInstance();
    return _MetricsCfg(
      pesoAlta: p.getDouble(_kPesoAlta) ?? 1.0,
      pesoMedia: p.getDouble(_kPesoMedia) ?? 0.7,
      pesoBaja: p.getDouble(_kPesoBaja) ?? 0.4,
      base: p.getString(_kBase) ?? 'asignadas',
      parcial: p.getBool(_kAvanceParcial) ?? true,
      sinPlazoEnTiempo: p.getBool(_kSinPlazoEnTiempo) ?? false,
    );
  }

  double _peso(Importancia? i, _MetricsCfg cfg) {
    switch (i) {
      case Importancia.alta:  return cfg.pesoAlta;
      case Importancia.media: return cfg.pesoMedia;
      case Importancia.baja:  return cfg.pesoBaja;
      default:                return cfg.pesoMedia; // neutro
    }
  }

  Future<List<ProductivityRow>> compute() async {
    final cfg = await _loadCfg();
    final tareas = await svc.obtenerTodas(); // en v1 no filtramos por período (se podría ampliar)
    final responsables = await svc.listarResponsables();

    // Index por responsable
    final map = <int, List<Tarea>>{};
    for (final t in tareas) {
      (map[t.responsableId] ??= []).add(t);
    }

    final out = <ProductivityRow>[];

    for (final r in responsables) {
      final list = map[r.id] ?? const <Tarea>[];

      // Filtrado básico según "base"
      List<Tarea> baseList;
      switch (cfg.base) {
        case 'cerradas':
          baseList = list.where((t) => t.estado == EstadoTarea.completado).toList();
          break;
        case 'en_curso':
          baseList = list.where((t) => t.estado == EstadoTarea.pendiente || (t.avancePorcentaje ?? 0) > 0).toList();
          break;
        case 'asignadas':
        default:
          baseList = list; // todo lo asignado
      }

      final bap = baseList.fold<double>(0.0, (acc, t) => acc + _peso(t.importancia, cfg));
      final ecp = baseList.fold<double>(0.0, (acc, t) {
        final credit = (t.estado == EstadoTarea.completado)
            ? 1.0
            : (cfg.parcial ? ((t.avancePorcentaje ?? 0) / 100.0) : 0.0);
        return acc + _peso(t.importancia, cfg) * credit;
      });
      final prod = bap > 0 ? (ecp / bap) * 100.0 : 0.0;

      final cerradas = list.where((t) => t.estado == EstadoTarea.completado).length;
      final pendientes = list.length - cerradas;

      // A tiempo % (simple: cerradas en/antes del plazo / cerradas)
      int cerradasEnTiempo = 0;
      for (final t in list.where((t) => t.estado == EstadoTarea.completado)) {
        // En v1 no guardamos "fecha de cierre"; asumimos actualizado_en como proxy
        final closedAt = t.actualizadoEn;
        if (t.plazo == null && !cfg.sinPlazoEnTiempo) continue;
        if (t.plazo == null && cfg.sinPlazoEnTiempo) {
          cerradasEnTiempo++;
          continue;
        }
        if (closedAt.isBefore(DateTime(t.plazo!.year, t.plazo!.month, t.plazo!.day).add(const Duration(days: 1)))) {
          cerradasEnTiempo++;
        }
      }
      final aTiempo = cerradas > 0 ? (cerradasEnTiempo / cerradas) * 100.0 : 0.0;

      // Throughput simple: número de cerradas (ponderado se puede añadir en v1.1)
      final throughput = cerradas.toDouble();

      out.add(ProductivityRow(
        responsableId: r.id,
        responsableNombre: r.nombre,
        bap: double.parse(bap.toStringAsFixed(2)),
        ecp: double.parse(ecp.toStringAsFixed(2)),
        productividad: double.parse(prod.toStringAsFixed(1)),
        cerradas: cerradas,
        pendientes: pendientes,
        aTiempo: double.parse(aTiempo.toStringAsFixed(1)),
        throughput: throughput,
      ));
    }

    // Orden descendente por productividad
    out.sort((a, b) => b.productividad.compareTo(a.productividad));
    return out;
  }
}

class _MetricsCfg {
  final double pesoAlta, pesoMedia, pesoBaja;
  final String base;
  final bool parcial, sinPlazoEnTiempo;
  _MetricsCfg({
    required this.pesoAlta,
    required this.pesoMedia,
    required this.pesoBaja,
    required this.base,
    required this.parcial,
    required this.sinPlazoEnTiempo,
  });
}