import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsSystem extends StatefulWidget {
  const SettingsSystem({super.key});

  @override
  State<SettingsSystem> createState() => _SettingsSystemState();
}

class _SettingsSystemState extends State<SettingsSystem> {
  // Claves
  static const _kDark = 'ui.dark';
  static const _kSaver = 'sys.saver';
  static const _kSavAnim = 'sys.saver.anim';
  static const _kSavPre = 'sys.saver.precarga';
  static const _kSavFx = 'sys.saver.fx';
  static const _kSavRef = 'sys.saver.refrescos';
  static const _kSavSeg = 'sys.saver.seguimiento.pause';

  static const _kShareWa = 'share.wa';
  static const _kShareMail = 'share.mail';
  static const _kShareTeams = 'share.teams';

  bool _dark = false;
  bool _saver = false;
  bool _savAnim = true;
  bool _savPre = true;
  bool _savFx = true;
  bool _savRef = true;
  bool _savSeg = false;

  bool _wa = true;
  bool _mail = false;
  bool _teams = false;

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _dark = p.getBool(_kDark) ?? false;
      _saver = p.getBool(_kSaver) ?? false;
      _savAnim = p.getBool(_kSavAnim) ?? true;
      _savPre = p.getBool(_kSavPre) ?? true;
      _savFx = p.getBool(_kSavFx) ?? true;
      _savRef = p.getBool(_kSavRef) ?? true;
      _savSeg = p.getBool(_kSavSeg) ?? false;

      _wa = p.getBool(_kShareWa) ?? true;
      _mail = p.getBool(_kShareMail) ?? false;
      _teams = p.getBool(_kShareTeams) ?? false;

      _loading = false;
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kDark, _dark);
    await p.setBool(_kSaver, _saver);
    await p.setBool(_kSavAnim, _savAnim);
    await p.setBool(_kSavPre, _savPre);
    await p.setBool(_kSavFx, _savFx);
    await p.setBool(_kSavRef, _savRef);
    await p.setBool(_kSavSeg, _savSeg);

    await p.setBool(_kShareWa, _wa);
    await p.setBool(_kShareMail, _mail);
    await p.setBool(_kShareTeams, _teams);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ajustes de sistema guardados.')));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile.adaptive(
          value: _dark,
          onChanged: (v) => setState(() => _dark = v),
          title: const Text('Modo oscuro'),
        ),
        const Divider(),
        SwitchListTile.adaptive(
          value: _saver,
          onChanged: (v) => setState(() => _saver = v),
          title: const Text('Modo ahorro'),
          subtitle: const Text('Reduce animaciones, precargas y efectos para ahorrar batería'),
        ),
        if (_saver) ...[
          CheckboxListTile(
            value: _savAnim,
            onChanged: (v) => setState(() => _savAnim = v ?? true),
            title: const Text('Reducir animaciones'),
          ),
          CheckboxListTile(
            value: _savPre,
            onChanged: (v) => setState(() => _savPre = v ?? true),
            title: const Text('Limitar precargas'),
          ),
          CheckboxListTile(
            value: _savFx,
            onChanged: (v) => setState(() => _savFx = v ?? true),
            title: const Text('Desactivar efectos visuales'),
          ),
          CheckboxListTile(
            value: _savRef,
            onChanged: (v) => setState(() => _savRef = v ?? true),
            title: const Text('Limitar refrescos en pantalla'),
          ),
          CheckboxListTile(
            value: _savSeg,
            onChanged: (v) => setState(() => _savSeg = v ?? false),
            title: const Text('Pausar alertas de seguimiento no críticas'),
          ),
        ],
        const Divider(),
        const Text('Canales de compartir', style: TextStyle(fontWeight: FontWeight.w600)),
        SwitchListTile.adaptive(
          value: _wa,
          onChanged: (v) => setState(() => _wa = v),
          title: const Text('WhatsApp'),
        ),
        SwitchListTile.adaptive(
          value: _mail,
          onChanged: (v) => setState(() => _mail = v),
          title: const Text('Correo'),
        ),
        SwitchListTile.adaptive(
          value: _teams,
          onChanged: (v) => setState(() => _teams = v),
          title: const Text('Microsoft Teams'),
        ),
        const SizedBox(height: 12),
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