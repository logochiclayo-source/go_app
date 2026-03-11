import 'package:path/path.dart' as p;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../shared/utils.dart';
import '../../data/models.dart';
import '../attachments/attachment_service.dart';
import '../attachments/attachment_picker.dart';
import 'task_service.dart';
import 'task_form.dart';
import 'followup_timeline.dart';

class TaskDetailScreen extends StatefulWidget {
  final int tareaId;
  final String usuario;

  const TaskDetailScreen({super.key, required this.tareaId, required this.usuario});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  final _svc = TaskService();
  final _att = AttachmentService();

  Tarea? _t;
  bool _loading = true;
  List<Adjunto> _adjuntos = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _loading = true);
    final t = await _svc.obtenerPorId(widget.tareaId);
    final aj = await _att.listarPorTarea(widget.tareaId);
    setState(() {
      _t = t;
      _adjuntos = aj;
      _loading = false;
    });
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _marcarCompletada() async {
    if (_t == null) return;
    await _svc.marcarCompletada(id: _t!.id, usuario: widget.usuario);
    _snack('Tarea marcada como completada.');
    await _cargar();
  }

  Future<void> _editar() async {
    if (_t == null) return;
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TaskForm(tareaId: _t!.id)),
    );
    if (ok == true) await _cargar();
  }

  Future<void> _agregarAdjunto() async {
    if (_t == null) return;
    await showModalBottomSheet(
      context: context,
      builder: (_) => AttachmentPickerSheet(tareaId: _t!.id, onAdded: _cargar),
    );
  }

  Future<void> _compartirAdjunto(Adjunto a) async {
    try {
      final f = File(a.uri);
      if (!await f.exists()) {
        _snack('El archivo no se encuentra.');
        return;
      }
      await Share.shareXFiles(
        [XFile(f.path, mimeType: a.mime)],
        text: 'Adjunto de la tarea: ${_t?.titulo ?? ''}',
      );
    } catch (_) {
      _snack('No se pudo compartir el archivo.');
    }
  }

  Future<void> _eliminarAdjunto(Adjunto a) async {
    await _att.eliminarAdjunto(a.id);
    await _cargar();
    _snack('Adjunto eliminado.');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_t == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detalle de tarea')),
        body: const Center(child: Text('No se encontró la tarea.')),
      );
    }

    final t = _t!;
    final hoy = DateTime.now();
    final plazoTxt = t.plazo != null
        ? 'Plazo: ${fmtDate(t.plazo!)} — ${etiquetaPlazo(t.plazo, hoy)}'
        : 'Sin Plazo';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de tarea'),
        actions: [
          IconButton(onPressed: _editar, icon: const Icon(Icons.edit)),
          IconButton(onPressed: _marcarCompletada, icon: const Icon(Icons.check)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _agregarAdjunto,
        icon: const Icon(Icons.attach_file),
        label: const Text('Adjuntar'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(t.titulo, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(plazoTxt),
          if (t.area != null && t.area!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Área: ${t.area!}'),
          ],
          if (t.importancia != null) ...[
            const SizedBox(height: 4),
            Text('Importancia: ${t.importancia!.name.toUpperCase()}'),
          ],
          if (t.notas != null && t.notas!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Notas:\n${t.notas!}'),
          ],
          if (t.avancePorcentaje != null) ...[
            const SizedBox(height: 8),
            Text('Avance: ${t.avancePorcentaje}%'),
          ],
          if (t.proximoSeguimiento != null) ...[
            const SizedBox(height: 4),
            Text('Próximo seguimiento: ${fmtDate(t.proximoSeguimiento!)}'),
          ],

          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),
          Text('Adjuntos', style: Theme.of(context).textTheme.titleMedium),

          if (_adjuntos.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('No hay adjuntos aún. Usa el botón “Adjuntar”.'),
            )
          else
            ..._adjuntos.map((a) => Card(
              child: ListTile(
                leading: Icon(_iconForMime(a.mime)),
                title: Text(p.basename(a.uri)),
                subtitle: Text('${(a.bytes ?? 0)} bytes${a.mime != null ? ' · ${a.mime}' : ''}'),
                trailing: Wrap(
                  spacing: 8,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.ios_share),
                      onPressed: () => _compartirAdjunto(a),
                      tooltip: 'Compartir',
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => _eliminarAdjunto(a),
                      tooltip: 'Eliminar',
                    ),
                  ],
                ),
              ),
            )),

          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),
          Text('Seguimiento / Avances', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          FollowupTimeline(tareaId: t.id, usuario: widget.usuario, onChanged: _cargar),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

IconData _iconForMime(String? mime) {
  final m = (mime ?? '').toLowerCase();
  if (m.startsWith('image/')) return Icons.image;
  if (m == 'application/pdf') return Icons.picture_as_pdf;
  if (m.contains('word')) return Icons.description;
  if (m.contains('excel') || m.contains('sheet')) return Icons.grid_on;
  return Icons.attach_file;
}