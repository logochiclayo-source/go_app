import 'package:sqflite/sqflite.dart';

/// Mantener sincronizado con la versión en db.dart
const int kDbVersion = 3;

/// Crea el esquema inicial (v1)
Future<void> createV1(Database db) async {
  await db.execute('''
    CREATE TABLE responsables(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nombre TEXT NOT NULL,
      nombre_corto TEXT NOT NULL,
      telefono_e164 TEXT NOT NULL
    );
  ''');

  await db.execute('''
    CREATE TABLE tareas(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      titulo TEXT NOT NULL,
      responsable_id INTEGER NOT NULL,
      plazo INTEGER NULL,
      estado TEXT NOT NULL,
      area TEXT NULL,
      notas TEXT NULL,
      creado_en INTEGER NOT NULL,
      actualizado_en INTEGER NOT NULL,
      FOREIGN KEY(responsable_id) REFERENCES responsables(id)
    );
  ''');

  await db.execute('''
    CREATE TABLE historial(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      tarea_id INTEGER NOT NULL,
      fecha_hora INTEGER NOT NULL,
      usuario TEXT NOT NULL,
      campo TEXT NOT NULL,
      valor_anterior TEXT NULL,
      valor_nuevo TEXT NULL,
      FOREIGN KEY(tarea_id) REFERENCES tareas(id)
    );
  ''');
}

/// Migración a v2: importancia, avances, proximo_seguimiento
Future<void> migrateToV2(Database db) async {
  await db.execute("ALTER TABLE tareas ADD COLUMN importancia TEXT NULL");
  await db.execute("ALTER TABLE tareas ADD COLUMN avance_porcentaje INTEGER NULL");
  await db.execute("ALTER TABLE tareas ADD COLUMN proximo_seguimiento INTEGER NULL");

  await db.execute('''
    CREATE TABLE avances(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      tarea_id INTEGER NOT NULL,
      fecha_hora INTEGER NOT NULL,
      usuario TEXT NOT NULL,
      comentario TEXT NOT NULL,
      estado TEXT NULL,
      porcentaje INTEGER NULL,
      FOREIGN KEY(tarea_id) REFERENCES tareas(id)
    );
  ''');
}

/// Migración a v3: recurrencia + adjuntos + algunos índices
Future<void> migrateToV3(Database db) async {
  await db.execute("ALTER TABLE tareas ADD COLUMN es_recurrente INTEGER NOT NULL DEFAULT 0");
  await db.execute("ALTER TABLE tareas ADD COLUMN tipo_recurrencia TEXT NOT NULL DEFAULT 'ninguna'");
  await db.execute("ALTER TABLE tareas ADD COLUMN inicio_recurrencia INTEGER NULL");
  await db.execute("ALTER TABLE tareas ADD COLUMN fin_recurrencia INTEGER NULL");
  await db.execute("ALTER TABLE tareas ADD COLUMN recurrence_id TEXT NULL");
  await db.execute("ALTER TABLE tareas ADD COLUMN proxima_ocurrencia INTEGER NULL");

  await db.execute('''
    CREATE TABLE adjuntos(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      tarea_id INTEGER NOT NULL,
      uri TEXT NOT NULL,
      mime TEXT NULL,
      bytes INTEGER NULL,
      FOREIGN KEY(tarea_id) REFERENCES tareas(id)
    );
  ''');

  // Índices para rendimiento
  await db.execute("CREATE INDEX IF NOT EXISTS idx_tareas_responsable ON tareas(responsable_id)");
  await db.execute("CREATE INDEX IF NOT EXISTS idx_tareas_plazo ON tareas(plazo)");
  await db.execute("CREATE INDEX IF NOT EXISTS idx_tareas_estado ON tareas(estado)");
  await db.execute("CREATE INDEX IF NOT EXISTS idx_tareas_importancia ON tareas(importancia)");
}