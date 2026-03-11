import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../shared/constants.dart';
import '../../shared/utils.dart';
import '../../data/models.dart';
import '../tasks/task_service.dart';

class ExportPdf {
  static Future<File> generarPdf(TaskService svc) async {
    final now = DateTime.now();
    final hoy = DateTime(now.year, now.month, now.day);
    final tareas = await svc.obtenerTodas();
    final responsables = await svc.listarResponsables();

    final pdf = pw.Document();

    // ---- Portada simple
    pdf.addPage(
      pw.Page(
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Reporte GO', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.Text('Generado: ${DateFormat('dd/MM/yyyy HH:mm').format(now)}'),
            pw.SizedBox(height: 20),
            pw.Text('Tareas (resumen)', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.Table.fromTextArray(
              headers: [
                'TAREA', 'RESP.', 'PLAZO', 'ESTADO', 'IMP.', 'DIAS/STATUS', 'AVANCE%', 'PROX.SEG.'
              ],
              data: [
                for (final t in tareas)
                  [
                    t.titulo,
                    _respNombre(responsables, t.responsableId),
                    t.plazo != null ? DateFormat('dd/MM/yyyy').format(t.plazo!) : '',
                    t.estado.name,
                    t.importancia?.name.toUpperCase() ?? '',
                    etiquetaPlazo(t.plazo, hoy),
                    (t.avancePorcentaje ?? 0).toString(),
                    t.proximoSeguimiento != null ? DateFormat('dd/MM/yyyy').format(t.proximoSeguimiento!) : '',
                  ]
              ],
              headerStyle: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignment: pw.Alignment.centerLeft,
              columnWidths: {
                0: const pw.FixedColumnWidth(170),
                1: const pw.FixedColumnWidth(70),
                2: const pw.FixedColumnWidth(50),
                3: const pw.FixedColumnWidth(55),
                4: const pw.FixedColumnWidth(35),
                5: const pw.FixedColumnWidth(75),
                6: const pw.FixedColumnWidth(45),
                7: const pw.FixedColumnWidth(55),
              },
            ),
          ],
        ),
      ),
    );

    // ---- Productividad
    final rowsProd = <List<String>>[];
    double peso(Importancia? i) {
      switch (i) {
        case Importancia.alta:
          return GoDefaults.pesoAlta;
        case Importancia.media:
          return GoDefaults.pesoMedia;
        case Importancia.baja:
          return GoDefaults.pesoBaja;
        default:
          return GoDefaults.pesoMedia;
      }
    }

    for (final r in responsables) {
      final tasksResp = tareas.where((t) => t.responsableId == r.id).toList();
      final bap = tasksResp.fold<double>(0.0, (acc, t) => acc + peso(t.importancia));
      final ecp = tasksResp.fold<double>(0.0, (acc, t) {
        final credit = (t.estado == EstadoTarea.completado) ? 1.0 : ((t.avancePorcentaje ?? 0) / 100.0);
        return acc + peso(t.importancia) * credit;
      });
      final prod = bap > 0 ? (ecp / bap) * 100.0 : 0.0;
      final cerradas = tasksResp.where((t) => t.estado == EstadoTarea.completado).length;
      final pendientes = tasksResp.length - cerradas;

      rowsProd.add([
        r.nombre,
        bap.toStringAsFixed(2),
        ecp.toStringAsFixed(2),
        '${prod.toStringAsFixed(1)}%',
        '$cerradas',
        '$pendientes',
      ]);
    }

    pdf.addPage(
      pw.Page(
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Productividad por responsable', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.Table.fromTextArray(
              headers: ['RESPONSABLE', 'ASIGNADAS (peso)', 'ECP', 'PRODUCTIVIDAD %', 'CERRADAS', 'PENDIENTES'],
              data: rowsProd,
              headerStyle: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignment: pw.Alignment.centerLeft,
              columnWidths: {
                0: const pw.FixedColumnWidth(160),
                1: const pw.FixedColumnWidth(85),
                2: const pw.FixedColumnWidth(60),
                3: const pw.FixedColumnWidth(85),
                4: const pw.FixedColumnWidth(55),
                5: const pw.FixedColumnWidth(65),
              },
            ),
          ],
        ),
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final name = 'GO_Reporte_${DateFormat('yyyyMMdd_HHmm').format(now)}.pdf';
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(await pdf.save(), flush: true);
    return file;
  }

  static String _respNombre(List<Responsable> respList, int id) {
    try {
      final r = respList.firstWhere((e) => e.id == id);
      return r.nombre;
    } catch (_) {
      return 'N/D';
    }
  }
}