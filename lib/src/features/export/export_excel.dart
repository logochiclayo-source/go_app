import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xl;

import '../../shared/constants.dart';
import '../../shared/utils.dart';
import '../../data/models.dart';
import '../tasks/task_service.dart';

class ExportExcel {
  static Future<File> generarExcel(TaskService svc) async {
    final now = DateTime.now();
    final hoy = DateTime(now.year, now.month, now.day);

    // 1) Datos
    final tareas = await svc.obtenerTodas();
    final responsables = await svc.listarResponsables();

    // 2) Libro y hojas
    final book = xl.Workbook();
    final shT = book.worksheets[0];
    shT.name = 'Tareas';

    // Estilos básicos
    final styleHeader = book.styles.add('header');
    styleHeader.bold = true;

    // ---- Hoja "Tareas"
    final cols = <String>[
      'TAREA',
      'RESPONSABLE',
      'PLAZO',
      'ESTADO',
      'IMPORTANCIA',
      'DIAS/STATUS',
      'AVANCE%',
      'PROX. SEGUIMIENTO',
      'RECURRENTE',
      'TIPO REC.',
      'ÁREA',
      'NOTAS',
      'CREADO',
      'ACTUALIZADO',
    ];

    for (var c = 0; c < cols.length; c++) {
      final cell = shT.getRangeByIndex(1, c + 1);
      cell.setText(cols[c]);
      cell.cellStyle = styleHeader;
      shT.autoFitColumn(c + 1);
    }

    int row = 2;
    String rNombre(int id) {
      final r = responsables.where((x) => x.id == id).toList();
      return r.isEmpty ? 'N/D' : r.first.nombre;
    }

    String impToTxt(Importancia? i) =>
        i == null ? '' : i.name.toUpperCase();

    for (final t in tareas) {
      final isRec = t.esRecurrente ? 'Sí' : 'No';
      final tipoRec = t.tipoRecurrencia.name;

      shT.getRangeByIndex(row, 1).setText(t.titulo);
      shT.getRangeByIndex(row, 2).setText(rNombre(t.responsableId));
      shT.getRangeByIndex(row, 3).setText(t.plazo != null ? DateFormat('dd/MM/yyyy').format(t.plazo!) : '');
      shT.getRangeByIndex(row, 4).setText(t.estado.name);
      shT.getRangeByIndex(row, 5).setText(impToTxt(t.importancia));
      shT.getRangeByIndex(row, 6).setText(etiquetaPlazo(t.plazo, hoy));
      shT.getRangeByIndex(row, 7).setNumber((t.avancePorcentaje ?? 0).toDouble());
      shT.getRangeByIndex(row, 8).setText(t.proximoSeguimiento != null ? DateFormat('dd/MM/yyyy').format(t.proximoSeguimiento!) : '');
      shT.getRangeByIndex(row, 9).setText(isRec);
      shT.getRangeByIndex(row, 10).setText(tipoRec);
      shT.getRangeByIndex(row, 11).setText(t.area ?? '');
      shT.getRangeByIndex(row, 12).setText(t.notas ?? '');
      shT.getRangeByIndex(row, 13).setText(DateFormat('dd/MM/yyyy HH:mm').format(t.creadoEn));
      shT.getRangeByIndex(row, 14).setText(DateFormat('dd/MM/yyyy HH:mm').format(t.actualizadoEn));

      row++;
    }
    // Auto-ajuste simple
    for (var c = 1; c <= cols.length; c++) {
      shT.autoFitColumn(c);
    }

    // ---- Hoja "Productividad"
    final shP = book.worksheets.addWithName('Productividad');

    final pCols = <String>[
      'RESPONSABLE',
      'ASIGNADAS (peso)',
      'ECP (equivalente completado ponderado)',
      'PRODUCTIVIDAD %',
      'CERRADAS',
      'PENDIENTES',
    ];

    for (var c = 0; c < pCols.length; c++) {
      final cell = shP.getRangeByIndex(1, c + 1);
      cell.setText(pCols[c]);
      cell.cellStyle = styleHeader;
      shP.autoFitColumn(c + 1);
    }

    double peso(Importancia? i) {
      switch (i) {
        case Importancia.alta:
          return GoDefaults.pesoAlta;
        case Importancia.media:
          return GoDefaults.pesoMedia;
        case Importancia.baja:
          return GoDefaults.pesoBaja;
        default:
          return GoDefaults.pesoMedia; // neutro si no hay importancia
      }
    }

    int rRow = 2;
    for (final r in responsables) {
      final tasksResp = tareas.where((t) => t.responsableId == r.id).toList();

      final bap = tasksResp.fold<double>(0.0, (acc, t) => acc + peso(t.importancia));
      // Crédito: completada = 1.0; pendiente = %avance/100
      final ecp = tasksResp.fold<double>(0.0, (acc, t) {
        final credit = (t.estado == EstadoTarea.completado)
            ? 1.0
            : ((t.avancePorcentaje ?? 0) / 100.0);
        return acc + peso(t.importancia) * credit;
      });
      final prod = bap > 0 ? (ecp / bap) * 100.0 : 0.0;

      final cerradas = tasksResp.where((t) => t.estado == EstadoTarea.completado).length;
      final pendientes = tasksResp.length - cerradas;

      shP.getRangeByIndex(rRow, 1).setText(r.nombre);
      shP.getRangeByIndex(rRow, 2).setNumber(bap);
      shP.getRangeByIndex(rRow, 3).setNumber(ecp);
      shP.getRangeByIndex(rRow, 4).setNumber(prod);
      shP.getRangeByIndex(rRow, 5).setNumber(cerradas.toDouble());
      shP.getRangeByIndex(rRow, 6).setNumber(pendientes.toDouble());

      rRow++;
    }
    for (var c = 1; c <= pCols.length; c++) {
      shP.autoFitColumn(c);
    }

    // 3) Guardar archivo
    final bytes = book.saveAsStream();
    book.dispose();

    final dir = await getApplicationDocumentsDirectory();
    final name = 'GO_Reporte_${DateFormat('yyyyMMdd_HHmm').format(now)}.xlsx';
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}