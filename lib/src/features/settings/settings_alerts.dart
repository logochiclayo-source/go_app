import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../alerts/alerts_scheduler.dart';
import '../tasks/task_service.dart';

class SettingsAlerts extends StatefulWidget {
  const SettingsAlerts({super.key});

  @override
  State<SettingsAlerts> createState() => _SettingsAlertsState();
}

class _SettingsAlertsState extends State<SettingsAlerts> {
  // Keys
  static const _kPlazoEnabled = 'alerts.deadline.enabled';
  static const _kPlazoHour = 'alerts.deadline.hour';
  static const _kAltaEnabled = 'alerts.high.enabled';
  static const _kAltaHour = 'alerts.high.hour';
  static const _kSegEnabled = 'alerts.followup.enabled';
  static const _kSegHour = 'alerts.followup.hour';

  bool _plazoOn = true;
  String _plazoH = '09:00';
  bool _altaOn = true;
  String _altaH = '08:30';
  bool _segOn = false;
  String _segH = '09:30';
  bool _loading = true;

  final _svc = TaskService();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _plazoOn = p.getBool(_kPlazoEnabled) ?? true;
      _plazoH = p.getString(_kPlazoHour) ?? '09:00';
      _altaOn = p.getBool(_kAltaEnabled) ?? true;
      _altaH = p.getString(_kAltaHour) ?? '08:30';
      _segOn  = p.getBool(_kSegEnabled) ?? false;
      _segH  = p.getString(_kSegHour) ?? '09:30';
      _loading = false;
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kPlazoEnabled, _plazoOn);
    await p.setString(_kPlazoHour, _plazoH);
    await p.setBool(_kAltaEnabled, _altaOn);
    await p.setString(_kAltaHour, _altaH);
    await p.setBool(_kSegEnabled, _segOn);
    await p.setString(_kSegHour, _segH);

    // Reprograma diarias con el scheduler
    final sch = AlertsScheduler(_svc);
    await sch.reprogramarDiarias();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Alertas guardadas y reprogramadas.')));
  }

  Future<void> _pickHour(Function(String) setValue, String initial) async {
    final parts = initial.split(':');
    final h0 = int.tryParse(parts[0]) ?? 9;
    final m0 = int.tryParse(parts[1]) ?? 0;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: h0, minute: m0),
      helpText: 'Selecciona hora',
      confirmText: 'Aceptar',
      cancelText: 'Cancelar',
    );
    if (t != null) {
      setValue('${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile.adaptive(
          value: _plazoOn,
          onChanged: (v) => setState(() => _plazoOn = v),
          title: const Text('Alertas por fecha (plazo)'),
          subtitle: const Text('Notificación diaria con las que vencen hoy'),
        ),
        Row(
          children: [
            Expanded(child: Text('Hora: $_plazoH')),
            OutlinedButton.icon(
              icon: const Icon(Icons.access_time),
              label: const Text('Cambiar'),
              onPressed: () => _pickHour((v) => _plazoH = v, _plazoH),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Divider(),
        const SizedBox(height: 8),
        SwitchListTile.adaptive(
          value: _altaOn,
          onChanged: (v) => setState(() => _altaOn = v),
          title: const Text('Resumen de prioridad ALTA'),
          subtitle: const Text('Notificación diaria con pendientes de Importancia ALTA'),
        ),
        Row(
          children: [
            Expanded(child: Text('Hora: $_altaH')),
            OutlinedButton.icon(
              icon: const Icon(Icons.access_time),
              label: const Text('Cambiar'),
              onPressed: () => _pickHour((v) => _altaH = v, _altaH),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Divider(),
        const SizedBox(height: 8),
        SwitchListTile.adaptive(
          value: _segOn,
          onChanged: (v) => setState(() => _segOn = v),
          title: const Text('Recordatorio de “Próximo seguimiento”'),
          subtitle: const Text('Agenda notificaciones en la fecha definida en el avance'),
        ),
        Row(
          children: [
            Expanded(child: Text('Hora: $_segH')),
            OutlinedButton.icon(
              icon: const Icon(Icons.access_time),
              label: const Text('Cambiar'),
              onPressed: () => _pickHour((v) => _segH = v, _segH),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: const Text('Guardar y reprogramar'),
          ),
        ),
      ],
    );
  }
}