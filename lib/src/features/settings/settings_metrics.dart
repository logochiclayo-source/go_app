import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsMetrics extends StatefulWidget {
  const SettingsMetrics({super.key});

  @override
  State<SettingsMetrics> createState() => _SettingsMetricsState();
}

class _SettingsMetricsState extends State<SettingsMetrics> {
  // Claves
  static const _kPesoAlta = 'metrics.weight.alta';
  static const _kPesoMedia = 'metrics.weight.media';
  static const _kPesoBaja = 'metrics.weight.baja';
  static const _kBase = 'metrics.base'; // 'asignadas' | 'en_curso' | 'cerradas'
  static const _kAvanceParcial = 'metrics.partial.enabled';
  static const _kSinPlazoEnTiempo = 'metrics.splazo.atiempo';

  final _altaCtrl = TextEditingController(text: '1.0');
  final _mediaCtrl = TextEditingController(text: '0.7');
  final _bajaCtrl = TextEditingController(text: '0.4');

  String _base = 'asignadas';
  bool _parcial = true;
  bool _sinPlazoEnTiempo = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    _altaCtrl.text = (p.getDouble(_kPesoAlta) ?? 1.0).toStringAsFixed(2);
    _mediaCtrl.text = (p.getDouble(_kPesoMedia) ?? 0.7).toStringAsFixed(2);
    _bajaCtrl.text = (p.getDouble(_kPesoBaja) ?? 0.4).toStringAsFixed(2);
    _base = p.getString(_kBase) ?? 'asignadas';
    _parcial = p.getBool(_kAvanceParcial) ?? true;
    _sinPlazoEnTiempo = p.getBool(_kSinPlazoEnTiempo) ?? false;
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    double _toD(TextEditingController c, double def) {
      final v = double.tryParse(c.text.replaceAll(',', '.')) ?? def;
      return v > 0 ? v : def;
    }

    await p.setDouble(_kPesoAlta, _toD(_altaCtrl, 1.0));
    await p.setDouble(_kPesoMedia, _toD(_mediaCtrl, 0.7));
    await p.setDouble(_kPesoBaja, _toD(_bajaCtrl, 0.4));
    await p.setString(_kBase, _base);
    await p.setBool(_kAvanceParcial, _parcial);
    await p.setBool(_kSinPlazoEnTiempo, _sinPlazoEnTiempo);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Métricas guardadas.')));
  }

  @override
  void dispose() {
    _altaCtrl.dispose();
    _mediaCtrl.dispose();
    _bajaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Pesos de Importancia (Productividad)', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _numField(_altaCtrl, 'ALTA')),
            const SizedBox(width: 8),
            Expanded(child: _numField(_mediaCtrl, 'MEDIA')),
            const SizedBox(width: 8),
            Expanded(child: _numField(_bajaCtrl, 'BAJA')),
          ],
        ),
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 8),
        const Text('Base de Productividad', style: TextStyle(fontWeight: FontWeight.w600)),
        RadioListTile(
          value: 'asignadas',
          groupValue: _base,
          onChanged: (v) => setState(() => _base = v as String),
          title: const Text('Tareas asignadas en el período'),
        ),
        RadioListTile(
          value: 'en_curso',
          groupValue: _base,
          onChanged: (v) => setState(() => _base = v as String),
          title: const Text('Tareas en curso en el período'),
        ),
        RadioListTile(
          value: 'cerradas',
          groupValue: _base,
          onChanged: (v) => setState(() => _base = v as String),
          title: const Text('Tareas cerradas en el período'),
        ),
        const SizedBox(height: 8),
        SwitchListTile.adaptive(
          value: _parcial,
          onChanged: (v) => setState(() => _parcial = v),
          title: const Text('Contabilizar avance parcial de pendientes'),
        ),
        SwitchListTile.adaptive(
          value: _sinPlazoEnTiempo,
          onChanged: (v) => setState(() => _sinPlazoEnTiempo = v),
          title: const Text('Incluir “sin plazo” en A tiempo %'),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: const Text('Guardar'),
          ),
        ),
      ],
    );
  }

  Widget _numField(TextEditingController c, String label) {
    return TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
    );
  }
}