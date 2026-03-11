import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../../shared/utils.dart';
import 'task_service.dart';
import 'date_quick_chooser.dart';

class FollowupTimeline extends StatefulWidget {
  final int tareaId;
  final String usuario;
  final Future<void> Function()? onChanged;

  const FollowupTimeline({
    super.key,
    required this.tareaId,
    required this.usuario,
    this.onChanged,
  });

  @override
  State<FollowupTimeline> createState() => _FollowupTimelineState();
}

class _FollowupTimelineState extends State<FollowupTimeline> {
  final _svc = TaskService();
  List<Avance> _avances = [];
  bool _loading = true;

  // Nuevo avance (form)
  final _comentarioCtrl = TextEditingController();
  EstadoIntermedio? _estadoIntermedio;
  int _porcentaje = 0;
  DateTime? _proximoSeguimiento;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _loading = true);
    final list = await _svc.listarAvances(widget.tareaId);
    setState(() {
      _avances = list;
      _loading = false;
    });
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _guardarAvance() async {
    final c = _comentarioCtrl.text.trim();
    if (c.isEmpty) {
      _snack('Escribe un comentario breve del avance.');
      return;
    }
    await _svc.agregarAvance(
      tareaId: widget.tareaId,
      usuario: widget.usuario,
      comentario: c,
      estadoIntermedio: _estadoIntermedio,
      porcentaje: _porcentaje,
      proximoSeguimiento: _proximoSeguimiento,
    );
    _comentarioCtrl.clear();
    setState(() {
      _estadoIntermedio = null;
      _porcentaje = 0;
      _proximoSeguimiento = null;
    });
    await _cargar();
    if (widget.onChanged != null) await widget.onChanged!();
    _snack('Avance registrado.');
  }

  @override
  void dispose() {
    _comentarioCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Lista de avances
        if (_avances.isEmpty)
          const Text('Aún no hay avances.'),
        for (final a in _avances)
          ListTile(
            dense: true,
            leading: const Icon(Icons.bolt, color: Colors.amber),
            title: Text(a.comentario),
            subtitle: Text(
              '${fmtDateTime(a.fechaHora)}'
              '${a.estadoIntermedio != null ? ' · ${a.estadoIntermedio!.name.replaceAll('_', ' ')}' : ''}'
              '${a.porcentaje != null ? ' · ${a.porcentaje}%': ''}',
            ),
          ),

        const SizedBox(height: 12),
        const Divider(),
        const SizedBox(height: 8),
        Text('Agregar avance', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),

        TextField(
          controller: _comentarioCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Comentario',
            hintText: '¿Qué se avanzó o qué bloquea?',
          ),
        ),
        const SizedBox(height: 8),

        DropdownButtonFormField<EstadoIntermedio>(
          value: _estadoIntermedio,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Estado (opcional)'),
          items: const [
            DropdownMenuItem(value: EstadoIntermedio.en_curso, child: Text('En curso')),
            DropdownMenuItem(value: EstadoIntermedio.bloqueada, child: Text('Bloqueada')),
            DropdownMenuItem(value: EstadoIntermedio.en_espera, child: Text('En espera')),
          ],
          onChanged: (v) => setState(() => _estadoIntermedio = v),
        ),
        const SizedBox(height: 8),

        // % Avance
        Row(
          children: [
            const Text('Avance:'),
            Expanded(
              child: Slider(
                value: _porcentaje.toDouble(),
                min: 0,
                max: 100,
                divisions: 20,
                label: '$_porcentaje%',
                onChanged: (v) => setState(() => _porcentaje = v.toInt()),
              ),
            ),
            SizedBox(
              width: 48,
              child: Text('$_porcentaje%'),
            ),
          ],
        ),
        const SizedBox(height: 8),

        const Text('Próximo seguimiento (opcional)'),
        const SizedBox(height: 6),
        DateQuickChooser(
          value: _proximoSeguimiento,
          onChanged: (d) => setState(() => _proximoSeguimiento = d),
        ),
        if (_proximoSeguimiento != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Seleccionado: ${fmtDate(_proximoSeguimiento!)}'),
          ),

        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _guardarAvance,
            icon: const Icon(Icons.send),
            label: const Text('Guardar avance'),
          ),
        ),
      ],
    );
  }
}