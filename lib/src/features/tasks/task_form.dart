import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../../shared/utils.dart';
import 'task_service.dart';
import 'date_quick_chooser.dart';

class TaskForm extends StatefulWidget {
  final int? tareaId; // null = crear

  const TaskForm({super.key, this.tareaId});

  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {
  final _svc = TaskService();

  final _tituloCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _notasCtrl = TextEditingController();

  List<Responsable> _responsables = [];
  int? _responsableId;
  DateTime? _plazo;
  Importancia? _importancia;

  // Recurrencia (tareas fijas)
  bool _esRecurrente = false;
  TipoRecurrencia _tipoRecurrencia = TipoRecurrencia.ninguna;
  DateTime? _inicioRecurrencia;
  DateTime? _finRecurrencia;

  bool _loading = true;
  bool _editMode = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final resps = await _svc.listarResponsables();
    setState(() {
      _responsables = resps;
      if (_responsables.isNotEmpty) {
        _responsableId ??= _responsables.first.id;
      }
    });

    if (widget.tareaId != null) {
      final t = await _svc.obtenerPorId(widget.tareaId!);
      if (t != null) {
        _editMode = true;
        _tituloCtrl.text = t.titulo;
        _responsableId = t.responsableId;
        _plazo = t.plazo;
        _importancia = t.importancia;
        _areaCtrl.text = t.area ?? '';
        _notasCtrl.text = t.notas ?? '';

        _esRecurrente = t.esRecurrente;
        _tipoRecurrencia = t.tipoRecurrencia;
        _inicioRecurrencia = t.inicioRecurrencia;
        _finRecurrencia = t.finRecurrencia;
      }
    }

    setState(() => _loading = false);
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _guardar() async {
    final titulo = _tituloCtrl.text.trim();
    if (titulo.isEmpty) {
      _snack('El título es obligatorio.');
      return;
    }
    if (_responsableId == null) {
      _snack('Selecciona un responsable.');
      return;
    }

    if (_editMode) {
      await _svc.actualizarTarea(
        id: widget.tareaId!,
        titulo: titulo,
        responsableId: _responsableId!,
        plazo: _plazo,
        importancia: _importancia,
        area: _areaCtrl.text.trim().isEmpty ? null : _areaCtrl.text.trim(),
        notas: _notasCtrl.text.trim().isEmpty ? null : _notasCtrl.text.trim(),
        esRecurrente: _esRecurrente,
        tipoRecurrencia: _tipoRecurrencia,
        inicioRecurrencia: _inicioRecurrencia,
        finRecurrencia: _finRecurrencia,
      );
      _snack('Tarea actualizada.');
    } else {
      await _svc.crearTarea(
        titulo: titulo,
        responsableId: _responsableId!,
        plazo: _plazo,
        importancia: _importancia,
        area: _areaCtrl.text.trim().isEmpty ? null : _areaCtrl.text.trim(),
        notas: _notasCtrl.text.trim().isEmpty ? null : _notasCtrl.text.trim(),
        esRecurrente: _esRecurrente,
        tipoRecurrencia: _tipoRecurrencia,
        inicioRecurrencia: _inicioRecurrencia,
        finRecurrencia: _finRecurrencia,
      );
      _snack('Tarea creada.');
    }
    if (!mounted) return;
    Navigator.pop(context, true); // devolvemos true para refrescar listados.
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _areaCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_editMode ? 'Editar tarea' : 'Nueva tarea'),
        actions: [
          IconButton(onPressed: _guardar, icon: const Icon(Icons.save)),
        ],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _tituloCtrl,
              decoration: const InputDecoration(
                labelText: 'Título *',
                hintText: 'Describe la tarea',
              ),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<int>(
              value: _responsableId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Responsable *'),
              items: _responsables.map((r) {
                return DropdownMenuItem(
                  value: r.id,
                  child: Text(r.nombre),
                );
              }).toList(),
              onChanged: (v) => setState(() => _responsableId = v),
            ),
            const SizedBox(height: 12),

            // Plazo (rápido + calendario)
            const Text('Plazo'),
            const SizedBox(height: 6),
            DateQuickChooser(
              value: _plazo,
              onChanged: (d) => setState(() => _plazo = d),
            ),
            if (_plazo != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Seleccionado: ${fmtDate(_plazo!)}'),
              ),

            const SizedBox(height: 12),

            // Importancia
            DropdownButtonFormField<Importancia>(
              value: _importancia,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Importancia (opcional)'),
              items: const [
                DropdownMenuItem(value: Importancia.alta, child: Text('Alta')),
                DropdownMenuItem(value: Importancia.media, child: Text('Media')),
                DropdownMenuItem(value: Importancia.baja, child: Text('Baja')),
              ],
              onChanged: (v) => setState(() => _importancia = v),
            ),

            const SizedBox(height: 12),
            TextField(
              controller: _areaCtrl,
              decoration: const InputDecoration(labelText: 'Área (opcional)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notasCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notas (opcional)'),
            ),

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 8),

            // Recurrencia (tareas fijas)
            SwitchListTile.adaptive(
              value: _esRecurrente,
              onChanged: (v) => setState(() => _esRecurrente = v),
              title: const Text('Tarea fija (recurrente)'),
              subtitle: const Text('Diaria, semanal, quincenal, mensual o fechas específicas'),
            ),

            if (_esRecurrente) ...[
              DropdownButtonFormField<TipoRecurrencia>(
                value: _tipoRecurrencia,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Frecuencia'),
                items: const [
                  DropdownMenuItem(value: TipoRecurrencia.diaria, child: Text('Diaria')),
                  DropdownMenuItem(value: TipoRecurrencia.semanal, child: Text('Semanal')),
                  DropdownMenuItem(value: TipoRecurrencia.quincenal, child: Text('Quincenal')),
                  DropdownMenuItem(value: TipoRecurrencia.mensual, child: Text('Mensual')),
                  DropdownMenuItem(value: TipoRecurrencia.personalizada, child: Text('Fechas específicas')),
                ],
                onChanged: (v) => setState(() => _tipoRecurrencia = v ?? TipoRecurrencia.ninguna),
              ),
              const SizedBox(height: 8),

              // Rango opcional de vigencia de la recurrencia
              const Text('Vigencia (opcional)'),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.event_available),
                      label: Text(_inicioRecurrencia == null ? 'Inicio' : fmtDate(_inicioRecurrencia!)),
                      onPressed: () async {
                        final now = DateTime.now();
                        final sel = await showDatePicker(
                          context: context,
                          initialDate: _inicioRecurrencia ?? now,
                          firstDate: DateTime(now.year - 1),
                          lastDate: DateTime(now.year + 3),
                          helpText: 'Inicio de recurrente',
                        );
                        if (sel != null) setState(() => _inicioRecurrencia = DateTime(sel.year, sel.month, sel.day));
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.event_busy),
                      label: Text(_finRecurrencia == null ? 'Fin' : fmtDate(_finRecurrencia!)),
                      onPressed: () async {
                        final now = DateTime.now();
                        final sel = await showDatePicker(
                          context: context,
                          initialDate: _finRecurrencia ?? now,
                          firstDate: DateTime(now.year - 1),
                          lastDate: DateTime(now.year + 3),
                          helpText: 'Fin de recurrente',
                        );
                        if (sel != null) setState(() => _finRecurrencia = DateTime(sel.year, sel.month, sel.day));
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Nota: la generación automática de próximas ocurrencias se configura en Ajustes y se aplicará al completar la tarea.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],

            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _guardar,
              icon: const Icon(Icons.save),
              label: Text(_editMode ? 'Guardar cambios' : 'Crear tarea'),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}