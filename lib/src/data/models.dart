import 'package:flutter/foundation.dart';

/// Estados de la tarea
enum EstadoTarea { pendiente, completado }

/// Importancia (se usa también en productividad)
enum Importancia { alta, media, baja }

/// Estado intermedio en seguimiento
enum EstadoIntermedio { en_curso, bloqueada, en_espera }

/// Tipo de recurrencia para tareas fijas
enum TipoRecurrencia { ninguna, diaria, semanal, quincenal, mensual, personalizada }

@immutable
class Responsable {
  final int id;
  final String nombre;       // p.ej. "Mauricio Torres"
  final String nombreCorto;  // p.ej. "Mauricio"
  final String telefonoE164; // p.ej. "51960097823"

  const Responsable({
    required this.id,
    required this.nombre,
    required this.nombreCorto,
    required this.telefonoE164,
  });
}

@immutable
class Tarea {
  final int id;
  final String titulo;
  final int responsableId;
  final DateTime? plazo;                 // null = sin plazo
  final EstadoTarea estado;
  final Importancia? importancia;        // null = no definido
  final String? area;
  final String? notas;
  final int? avancePorcentaje;           // 0..100 (último avance)
  final DateTime? proximoSeguimiento;    // próxima revisión/recordatorio

  // Recurrencia
  final bool esRecurrente;
  final TipoRecurrencia tipoRecurrencia;
  final DateTime? inicioRecurrencia;
  final DateTime? finRecurrencia;
  final String? recurrenceId;            // serie
  final DateTime? proximaOcurrencia;     // próxima instancia sugerida

  final DateTime creadoEn;
  final DateTime actualizadoEn;

  const Tarea({
    required this.id,
    required this.titulo,
    required this.responsableId,
    required this.plazo,
    required this.estado,
    required this.importancia,
    required this.area,
    required this.notas,
    required this.avancePorcentaje,
    required this.proximoSeguimiento,
    required this.esRecurrente,
    required this.tipoRecurrencia,
    required this.inicioRecurrencia,
    required this.finRecurrencia,
    required this.recurrenceId,
    required this.proximaOcurrencia,
    required this.creadoEn,
    required this.actualizadoEn,
  });
}

@immutable
class Historial {
  final int id;
  final int tareaId;
  final DateTime fechaHora;
  final String usuario;        // ej. "jarmasm"
  final String campo;          // ej. "estado", "plazo", etc.
  final String? valorAnterior;
  final String? valorNuevo;

  const Historial({
    required this.id,
    required this.tareaId,
    required this.fechaHora,
    required this.usuario,
    required this.campo,
    required this.valorAnterior,
    required this.valorNuevo,
  });
}

@immutable
class Avance {
  final int id;
  final int tareaId;
  final DateTime fechaHora;
  final String usuario;
  final String comentario;
  final EstadoIntermedio? estadoIntermedio;
  final int? porcentaje; // 0..100

  const Avance({
    required this.id,
    required this.tareaId,
    required this.fechaHora,
    required this.usuario,
    required this.comentario,
    required this.estadoIntermedio,
    required this.porcentaje,
  });
}

@immutable
class Adjunto {
  final int id;
  final int tareaId;
  final String uri;      // content:// o file:// (almacenamiento privado)
  final String? mime;    // image/jpeg, application/pdf, etc.
  final int? bytes;      // tamaño aproximado

  const Adjunto({
    required this.id,
    required this.tareaId,
    required this.uri,
    required this.mime,
    required this.bytes,
  });
}