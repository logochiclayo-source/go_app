import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsVoice extends StatefulWidget {
  const SettingsVoice({super.key});

  @override
  State<SettingsVoice> createState() => _SettingsVoiceState();
}

class _SettingsVoiceState extends State<SettingsVoice> {
  static const _kLocale = 'voice.locale'; // 'es_PE' | 'es_ES'
  static const _kQuick = 'voice.quick.enabled';
  static const _kConfirm = 'voice.confirm.enabled';
  static const _kSeconds = 'voice.seconds';

  String _locale = 'es_PE';
  bool _quick = true;
  bool _confirm = true;
  double _seconds = 10;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    _locale = p.getString(_kLocale) ?? 'es_PE';
    _quick = p.getBool(_kQuick) ?? true;
    _confirm = p.getBool(_kConfirm) ?? true;
    _seconds = (p.getInt(_kSeconds) ?? 10).toDouble();
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kLocale, _locale);
    await p.setBool(_kQuick, _quick);
    await p.setBool(_kConfirm, _confirm);
    await p.setInt(_kSeconds, _seconds.toInt());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ajustes de voz guardados.')));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Idioma / variante'),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _locale,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'es_PE', child: Text('Español (Perú)')),
            DropdownMenuItem(value: 'es_ES', child: Text('Español (España)')),
          ],
          onChanged: (v) => setState(() => _locale = v ?? 'es_PE'),
        ),
        const SizedBox(height: 16),
        SwitchListTile.adaptive(
          value: _quick,
          onChanged: (v) => setState(() => _quick = v),
          title: const Text('Modo rápido'),
          subtitle: const Text('Interpretar frases cortas separadas por “—” o comas'),
        ),
        SwitchListTile.adaptive(
          value: _confirm,
          onChanged: (v) => setState(() => _confirm = v),
          title: const Text('Confirmar antes de guardar'),
        ),
        const SizedBox(height: 16),
        const Text('Tiempo máximo de escucha'),
        Slider(
          value: _seconds,
          min: 3,
          max: 15,
          divisions: 12,
          label: '${_seconds.toInt()} s',
          onChanged: (v) => setState(() => _seconds = v),
        ),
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
}