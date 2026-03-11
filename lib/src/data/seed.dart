import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:sqflite/sqflite.dart';
import 'db.dart';

/// Carga de datos iniciales en primer arranque:
/// - Responsables desde assets/seed/responsables.json
/// - 5 tareas de ejemplo para el primer responsable (si no hay tareas)
class DataSeeder {
  static Future<void> seedIfEmpty() async {
    final db = await GoDb.instance();

    // ¿Hay responsables?
    final cntResp = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM responsables'),
    ) ?? 0;

    if (cntResp == 0) {
      final raw = await rootBundle.loadString('assets/seed/responsables.json');
      final list = json.decode(raw) as List;
      for (final r in list) {
        await db.insert('responsables', {
          'nombre': r['nombre'],
          'nombre_corto': r['nombre_corto'],
          'telefono_e164': r['telefono_e164'],
        });
      }
    }

    // ¿Hay tareas?
    final cntTasks = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM tareas'),
    ) ?? 0;

    if (cntTasks == 0) {
      // Tomamos el primer responsable
      final r = await db.query('responsables', orderBy: 'id ASC', limit: 1);
      final int respId = r.isNotEmpty ? r.first['id'] as int : 1;

      final now = DateTime.now();
      final hoy = DateTime(now.year, now.month, now.day);
      final manana = hoy.add(const Duration(days: 1));

      Future<void> add(String titulo, DateTime? plazo) async {
        await db.insert('tareas', {
          'titulo': titulo,
          'responsable_id': respId,
          'plazo': plazo?.millisecondsSinceEpoch,
          'estado': 'pendiente',
          'area': null,
          'notas': null,
          'importancia': null,
          'avance_porcentaje': null,
          'proximo_seguimiento': null,
          'es_recurrente': 0,
          'tipo_recurrencia': 'ninguna',
          'inicio_recurrencia': null,
          'fin_recurrencia': null,
          'recurrence_id': null,
          'proxima_ocurrencia': null,
          'creado_en': now.millisecondsSinceEpoch,
          'actualizado_en': now.millisecondsSinceEpoch,
        });
      }

      await add('Lunas de Vitrina de carnes', hoy);
      await add('Reparación de Coches de clientes', hoy);
      await add('Implementar Vinil que faltan en Perfumería', manana);
      await add('Trabajo en colchones - Extender con tabla en filo de racks', null);
      await add('Arreglo de transformes de transferencia', null);
    }
  }
}