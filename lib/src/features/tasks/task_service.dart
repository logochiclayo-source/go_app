import 'package:sqflite/sqflite.dart';
import '../../data/db.dart';
import '../../data/models.dart';

class TaskService {
  Future<Database> get _db async => await GoDb.instance();

  // ----------------------------
  // Conversores / helpers
  // ----------------------------
  Tarea _toTarea(Map<String, Object?> m) {
    DateTime? _d(int? ms) => ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
    EstadoTarea _estado(String s) => s == 'completado' ? EstadoTarea.completado : EstadoTarea.pendiente;
    Importancia? _imp(String? s) {
      switch (s) {
        case 'alta': return Importancia.alta;
        case 'media': return Importancia.media;
        case 'baja': return Importancia.baja;
      }
      return null;
    }
    TipoRecurrencia _rec(String s) {
      switch (s) {
        case 'diaria': return TipoRecurrencia.diaria;
        case 'semanal': return TipoRecurrencia.semanal;
        case 'quincenal': return TipoRecurrencia.quincenal;
        case 'mensual': return TipoRecurrencia.mensual;
        case 'personalizada': return TipoRecurrencia.personalizada;
        default: return TipoRecurrencia.ninguna;
      }
    }

    return Tarea(
      id: m['id'] as int,
      titulo: m['titulo'] as String,
      responsableId: m['responsable_id'] as int,
      plazo: _d(m['plazo'] as int?),
      estado: _estado(m['estado'] as String),
      importancia: _imp(m['importancia'] as String?),
      area: m['area'] as String?,
      notas: m['notas'] as String?,
      avancePorcentaje: m['avance_porcentaje'] as int?,
      proximoSeguimiento: _d(m['proximo_seguimiento'] as int?),
      esRecurrente: (m['es_recurrente'] as int? ?? 0) == 1,
      tipoRecurrencia: _rec(m['tipo_recurrencia'] as String? ?? 'ninguna'),
      inicioRecurrencia: _d(m['inicio_recurrencia'] as int?),
      finRecurrencia: _d(m['fin_recurrencia'] as int?),
      recurrenceId: m['recurrence_id'] as String?,
      proximaOcurrencia: _d(m['proxima_ocurrencia'] as int?),
      creadoEn: DateTime.fromMillisecondsSinceEpoch(m['creado_en'] as int),
      actualizadoEn: DateTime.fromMillisecondsSinceEpoch(m['actualizado_en'] as int),
    );
  }

  Avance _toAvance(Map<String, Object?> m) {
    EstadoIntermedio? _ei(String? s) {
      switch (s) {
        case 'en_curso': return EstadoIntermedio.en_curso;
        case 'bloqueada': return EstadoIntermedio.bloqueada;
        case 'en_espera': return EstadoIntermedio.en_espera;
      }
      return null;
    }
    return Avance(
      id: m['id'] as int,
      tareaId: m['tarea_id'] as int,
      fechaHora: DateTime.fromMillisecondsSinceEpoch(m['fecha_hora'] as int),
      usuario: m['usuario'] as String,
      comentario: m['comentario'] as String,
      estadoIntermedio: _ei(m['estado'] as String?),
      porcentaje: m['porcentaje'] as int?,
    );
  }

  String? _impToDb(Importancia? imp) {
    switch (imp) {
      case Importancia.alta: return 'alta';
      case Importancia.media: return 'media';
      case Importancia.baja: return 'baja';
      default: return null;
    }
  }

  String _recToDb(TipoRecurrencia t) {
    switch (t) {
      case TipoRecurrencia.diaria: return 'diaria';
      case TipoRecurrencia.semanal: return 'semanal';
      case TipoRecurrencia.quincenal: return 'quincenal';
      case TipoRecurrencia.mensual: return 'mensual';
      case TipoRecurrencia.personalizada: return 'personalizada';
      case TipoRecurrencia.ninguna:
      default:
        return 'ninguna';
    }
  }

  // ----------------------------
  // Responsables
  // ----------------------------
  Future<List<Responsable>> listarResponsables() async {
    final db = await _db;
    final rows = await db.query('responsables', orderBy: 'nombre_corto ASC');
    return rows.map((r) => Responsable(
      id: r['id'] as int,
      nombre: r['nombre'] as String,
      nombreCorto: r['nombre_corto'] as String,
      telefonoE164: r['telefono_e164'] as String,
    )).toList();
  }

  Future<String> nombreResponsable(int id) async {
    final db = await _db;
    final r = await db.query('responsables', where: 'id=?', whereArgs: [id], limit: 1);
    if (r.isEmpty) return 'N/D';
    return r.first['nombre'] as String;
  }

  Future<String> nombreCortoResponsable(int id) async {
    final db = await _db;
    final r = await db.query('responsables', where: 'id=?', whereArgs: [id], limit: 1);
    if (r.isEmpty) return 'N/D';
    return r.first['nombre_corto'] as String;
  }

  Future<String> telefonoResponsable(int id) async {
    final db = await _db;
    final r = await db.query('responsables', where: 'id=?', whereArgs: [id], limit: 1);
    if (r.isEmpty) return '';
    return r.first['telefono_e164'] as String;
  }

  // ----------------------------
  // Tareas
  // ----------------------------
  Future<List<Tarea>> obtenerTodas({String? estado}) async {
    final db = await _db;
    final rows = await db.query(
      'tareas',
      where: estado != null ? 'estado=?' : null,
      whereArgs: estado != null ? [estado] : null,
      orderBy: 'plazo IS NULL, plazo ASC',
    );
    return rows.map(_toTarea).toList();
  }

  Future<List<Tarea>> obtenerPendientes({int? limit}) async {
    final db = await _db;
    final rows = await db.query(
      'tareas',
      where: 'estado=?',
      whereArgs: ['pendiente'],
      orderBy: 'plazo IS NULL, plazo ASC',
      limit: limit,
    );
    return rows.map(_toTarea).toList();
  }

  Future<Tarea?> obtenerPorId(int id) async {
    final db = await _db;
    final rows = await db.query('tareas', where: 'id=?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return _toTarea(rows.first);
  }

  Future<int> crearTarea({
    required String titulo,
    required int responsableId,
    DateTime? plazo,
    Importancia? importancia,
    String? area,
    String? notas,
    // Recurrencia
    bool esRecurrente = false,
    TipoRecurrencia tipoRecurrencia = TipoRecurrencia.ninguna,
    DateTime? inicioRecurrencia,
    DateTime? finRecurrencia,
    String? recurrenceId,
    DateTime? proximaOcurrencia,
  }) async {
    final db = await _db;
    final now = DateTime.now();
    return await db.insert('tareas', {
      'titulo': titulo,
      'responsable_id': responsableId,
      'plazo': plazo?.millisecondsSinceEpoch,
      'estado': 'pendiente',
      'area': area,
      'notas': notas,
      'importancia': _impToDb(importancia),
      'avance_porcentaje': null,
      'proximo_seguimiento': null,
      'es_recurrente': esRecurrente ? 1 : 0,
      'tipo_recurrencia': _recToDb(tipoRecurrencia),
      'inicio_recurrencia': inicioRecurrencia?.millisecondsSinceEpoch,
      'fin_recurrencia': finRecurrencia?.millisecondsSinceEpoch,
      'recurrence_id': recurrenceId,
      'proxima_ocurrencia': proximaOcurrencia?.millisecondsSinceEpoch,
      'creado_en': now.millisecondsSinceEpoch,
      'actualizado_en': now.millisecondsSinceEpoch,
    });
  }

  Future<void> actualizarTarea({
    required int id,
    required String titulo,
    required int responsableId,
    DateTime? plazo,
    Importancia? importancia,
    String? area,
    String? notas,
    int? avancePorcentaje,
    DateTime? proximoSeguimiento,
    // Recurrencia
    bool? esRecurrente,
    TipoRecurrencia? tipoRecurrencia,
    DateTime? inicioRecurrencia,
    DateTime? finRecurrencia,
    String? recurrenceId,
    DateTime? proximaOcurrencia,
  }) async {
    final db = await _db;
    await db.update('tareas', {
      'titulo': titulo,
      'responsable_id': responsableId,
      'plazo': plazo?.millisecondsSinceEpoch,
      'importancia': _impToDb(importancia),
      'area': area,
      'notas': notas,
      'avance_porcentaje': avancePorcentaje,
      'proximo_seguimiento': proximoSeguimiento?.millisecondsSinceEpoch,
      if (esRecurrente != null) 'es_recurrente': esRecurrente ? 1 : 0,
      if (tipoRecurrencia != null) 'tipo_recurrencia': _recToDb(tipoRecurrencia),
      'inicio_recurrencia': inicioRecurrencia?.millisecondsSinceEpoch,
      'fin_recurrencia': finRecurrencia?.millisecondsSinceEpoch,
      'recurrence_id': recurrenceId,
      'proxima_ocurrencia': proximaOcurrencia?.millisecondsSinceEpoch,
      'actualizado_en': DateTime.now().millisecondsSinceEpoch,
    }, where: 'id=?', whereArgs: [id]);
  }

  Future<void> marcarCompletada({
    required int id,
    required String usuario,
  }) async {
    final db = await _db;
    final row = await db.query('tareas', where: 'id=?', whereArgs: [id], limit: 1);
    if (row.isEmpty) return;

    await db.update('tareas', {
      'estado': 'completado',
      'actualizado_en': DateTime.now().millisecondsSinceEpoch,
    }, where: 'id=?', whereArgs: [id]);

    await db.insert('historial', {
      'tarea_id': id,
      'fecha_hora': DateTime.now().millisecondsSinceEpoch,
      'usuario': usuario,
      'campo': 'estado',
      'valor_anterior': 'pendiente',
      'valor_nuevo': 'completado',
    });
  }

  // ----------------------------
  // Avances (seguimiento)
  // ----------------------------
  Future<List<Avance>> listarAvances(int tareaId) async {
    final db = await _db;
    final rows = await db.query('avances',
        where: 'tarea_id=?', whereArgs: [tareaId], orderBy: 'fecha_hora DESC');
    return rows.map(_toAvance).toList();
  }

  Future<void> agregarAvance({
    required int tareaId,
    required String usuario,
    required String comentario,
    EstadoIntermedio? estadoIntermedio,
    int? porcentaje,
    DateTime? proximoSeguimiento,
  }) async {
    final db = await _db;
    final now = DateTime.now();
    await db.insert('avances', {
      'tarea_id': tareaId,
      'fecha_hora': now.millisecondsSinceEpoch,
      'usuario': usuario,
      'comentario': comentario,
      'estado': _estadoIntermedioToDb(estadoIntermedio),
      'porcentaje': porcentaje,
    });

    // Actualiza la tarea con último porcentaje / próximo seguimiento
    await db.update('tareas', {
      'avance_porcentaje': porcentaje,
      'proximo_seguimiento': proximoSeguimiento?.millisecondsSinceEpoch,
      'actualizado_en': now.millisecondsSinceEpoch,
    }, where: 'id=?', whereArgs: [tareaId]);

    // Auditoría
    await db.insert('historial', {
      'tarea_id': tareaId,
      'fecha_hora': now.millisecondsSinceEpoch,
      'usuario': usuario,
      'campo': 'avance',
      'valor_anterior': null,
      'valor_nuevo': 'avance=${porcentaje ?? 0}%; prox=${proximoSeguimiento?.toIso8601String()}',
    });
  }

  String? _estadoIntermedioToDb(EstadoIntermedio? e) {
    switch (e) {
      case EstadoIntermedio.en_curso: return 'en_curso';
      case EstadoIntermedio.bloqueada: return 'bloqueada';
      case EstadoIntermedio.en_espera: return 'en_espera';
      default: return null;
    }
  }
}