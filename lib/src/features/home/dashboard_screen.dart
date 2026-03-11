import 'package:share_plus/share_plus.dart';
import '../export/export_excel.dart';
import '../export/export_pdf.dart';
import '../wa/wa_service.dart';
import '../tasks/task_service.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../../shared/widgets/kpi_card.dart';
import '../../shared/widgets/chips_importancia.dart';
import '../../shared/utils.dart';
import '../../data/db.dart';
import '../../data/models.dart';
import 'nav_drawer.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
final svcTasks = TaskService();
  // Datos cargados
  List<Map<String, Object?>> _tareas = [];
  Map<int, String> _respNombreCorto = {};

  // KPIs
  int _kPend = 0;
  int _kHoy = 0;
  int _kVenc = 0;
  int _kSinPlazo = 0;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _loading = true);
    final db = await GoDb.instance();

    // Responsables (id -> nombre_corto)
    final respRows = await db.query('responsables');
    _respNombreCorto = {
      for (final r in respRows) (r['id'] as int): (r['nombre_corto'] as String),
    };

    // Tareas pendientes (orden: con plazo asc, luego sin plazo)
    final rows = await db.query(
      'tareas',
      where: 'estado = ?',
      whereArgs: ['pendiente'],
      orderBy: 'plazo IS NULL, plazo ASC',
    );
    _tareas = rows;

    // KPIs
    final hoy = DateTime.now();
    int pend = rows.length;
    int hoyCnt = 0, venc = 0, sinPlazo = 0;

    for (final r in rows) {
      final int? ms = r['plazo'] as int?;
      if (ms == null) {
        sinPlazo++;
        continue;
      }
      final p = DateTime.fromMillisecondsSinceEpoch(ms);
      final label = etiquetaPlazo(p, hoy);
      if (label == 'Vence hoy') hoyCnt++;
      else if (label.contains('vencido')) venc++;
    }

    setState(() {
      _kPend = pend;
      _kHoy = hoyCnt;
      _kVenc = venc;
      _kSinPlazo = sinPlazo;
      _loading = false;
    });
  }

  // Parse importancia -> enum
  Importancia? _parseImportancia(String? s) {
    if (s == null) return null;
    switch (s) {
      case 'alta': return Importancia.alta;
      case 'media': return Importancia.media;
      case 'baja': return Importancia.baja;
      default: return null;
    }
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _exportarExcel() async {
  try {
    setState(() => _loading = true);
    final f = await ExportExcel.generarExcel(svcTasks);
    setState(() => _loading = false);
    await Share.shareXFiles([XFile(f.path)], text: 'Reporte GO (Excel)');
  } catch (e) {
    setState(() => _loading = false);
    _snack('No se pudo generar el Excel.');
  }
  }

  Future<void> _exportarPdf() async {
    try {
      setState(() => _loading = true);
      final f = await ExportPdf.generarPdf(svcTasks);
      setState(() => _loading = false);
      await Share.shareXFiles([XFile(f.path)], text: 'Reporte GO (PDF)');
    } catch (e) {
      setState(() => _loading = false);
      _snack('No se pudo generar el PDF.');
    }
  }

  Future<void> _enviarWhatsappResumen(int responsableId) async {
    try {
      final texto = await WaService.generarTextoResponsable(responsableId, svcTasks);
      final tel = await svcTasks.telefonoResponsable(responsableId);
      if (tel.isEmpty) {
        _snack('El responsable no tiene teléfono configurado.');
        return;
      }
      await WaService.enviarTexto(tel, texto);
    } catch (_) {
      _snack('No se pudo abrir WhatsApp.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final hoy = DateTime.now();

    return Scaffold(
      appBar: AppBar(title: const Text('Panel General')),
      drawer: const NavDrawer(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _cargar,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      KpiCard(titulo: 'Pendientes', valor: _kPend, color: Colors.amber[800]!),
                      KpiCard(titulo: 'Vencen hoy', valor: _kHoy, color: Colors.orange[800]!),
                      KpiCard(titulo: 'Vencidas', valor: _kVenc, color: Colors.red[700]!),
                      KpiCard(titulo: 'Sin plazo', valor: _kSinPlazo, color: Colors.grey[700]!),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: _exportarExcel,
                        icon: const Icon(Icons.grid_on),
                        label: const Text('Exportar Excel'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _exportarPdf,
                        icon: const Icon(Icons.picture_as_pdf),
                        label: const Text('Exportar PDF'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Pendientes (máx. 20)', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),

                  for (final r in _tareas.take(20)) _itemTarea(r, hoy),
                  const SizedBox(height: 40),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _snack('Alta/Edición de tareas llegará en el bloque de Tareas.'),
        icon: const Icon(Icons.add),
        label: const Text('Nueva tarea'),
      ),
    );
  }

  Widget _itemTarea(Map<String, Object?> r, DateTime hoy) {
    final titulo = r['titulo'] as String;
    final int respId = r['responsable_id'] as int;
    final int? ms = r['plazo'] as int?;
    final String? impStr = r['importancia'] as String?;
    final imp = _parseImportancia(impStr);
    final nombre = _respNombreCorto[respId] ?? 'N/D';

    final plazoTxt = ms != null
        ? 'Plazo: ${fmtDate(DateTime.fromMillisecondsSinceEpoch(ms))} — ${etiquetaPlazo(DateTime.fromMillisecondsSinceEpoch(ms), hoy)}'
        : 'Sin Plazo';

    return ListTile(
      dense: true,
      title: Row(
        children: [
          Expanded(child: Text(titulo)),
          ChipImportancia(importancia: imp),
        ],
      ),
      subtitle: Text('$nombre · $plazoTxt'),
      trailing: IconButton(
        icon: const Icon(Icons.whatsapp),
        onPressed: () => _enviarWhatsappResumen(respId),
      ),
    );
  }
}