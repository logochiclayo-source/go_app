import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';

class AccessControlScreen extends StatefulWidget {
  const AccessControlScreen({super.key});

  @override
  State<AccessControlScreen> createState() => _AccessControlScreenState();
}

class _AccessControlScreenState extends State<AccessControlScreen> {
  static const _kMaster = 'ac.master.key'; // clave maestra (HMAC v1)
  static const _kIssued = 'ac.issued.list'; // json: [{serial, deviceId, used, revoked, exp}]

  String? _master;
  final _deviceIdCtrl = TextEditingController();
  final _expCtrl = TextEditingController(text: '24'); // horas
  List<Map<String, dynamic>> _issued = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final m = p.getString(_kMaster);
    final listStr = p.getString(_kIssued);
    setState(() {
      _master = m;
      _issued = listStr != null ? List<Map<String, dynamic>>.from(json.decode(listStr)) : [];
    });
  }

  Future<void> _saveIssued() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kIssued, json.encode(_issued));
  }

  Future<void> _genMaster() async {
    final p = await SharedPreferences.getInstance();
    // Genera una clave pseudo-aleatoria v1
    final now = DateTime.now().millisecondsSinceEpoch.toString();
    final rnd = now + DateTime.now().toIso8601String();
    final key = sha256.convert(utf8.encode(rnd)).toString();
    await p.setString(_kMaster, key);
    setState(() => _master = key);
  }

  String _hmac(String key, String data) {
    final h = Hmac(sha256, utf8.encode(key));
    return h.convert(utf8.encode(data)).toString();
  }

  Future<void> _emit() async {
    if (_master == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Primero genera la clave maestra.')));
      return;
    }
    final deviceId = _deviceIdCtrl.text.trim();
    if (deviceId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ingresa el DeviceID del responsable.')));
      return;
    }
    final expHrs = int.tryParse(_expCtrl.text) ?? 24;
    final expAt = DateTime.now().add(Duration(hours: expHrs)).millisecondsSinceEpoch;

    // serial único (hora + hash corto)
    final serial = DateTime.now().millisecondsSinceEpoch.toString();
    final payload = json.encode({
      'serial': serial,
      'device': deviceId,
      'role': 'responsable',
      'exp': expAt,
      'usages': 1,
    });
    final sig = _hmac(_master!, payload);
    final token = base64Url.encode(utf8.encode('$payload.$sig'));

    _issued.insert(0, {
      'serial': serial,
      'device': deviceId,
      'exp': expAt,
      'used': false,
      'revoked': false,
    });
    await _saveIssued();

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Serie emitida'),
        content: SelectableText(token),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar')),
        ],
      ),
    );
  }

  Future<void> _revoke(int index) async {
    _issued[index]['revoked'] = true;
    await _saveIssued();
    setState(() {});
  }

  @override
  void dispose() {
    _deviceIdCtrl.dispose();
    _expCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Control de acceso (Admin)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Clave maestra', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          if (_master == null)
            FilledButton.icon(
              onPressed: _genMaster,
              icon: const Icon(Icons.vpn_key),
              label: const Text('Generar clave maestra'),
            )
          else
            SelectableText('$_master', maxLines: 1),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),

          const Text('Emitir serie (un solo uso, atada a dispositivo)'),
          const SizedBox(height: 8),
          TextField(
            controller: _deviceIdCtrl,
            decoration: const InputDecoration(
              labelText: 'DeviceID del responsable',
              hintText: 'Ej: A12_ABC123',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 140,
                child: TextField(
                  controller: _expCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Expira en (horas)'),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _emit,
                icon: const Icon(Icons.qr_code),
                label: const Text('Emitir'),
              ),
            ],
          ),

          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 8),
          const Text('Series emitidas', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ..._issued.asMap().entries.map((e) {
            final idx = e.key; final it = e.value;
            final expAt = DateTime.fromMillisecondsSinceEpoch(it['exp'] as int);
            return Card(
              child: ListTile(
                title: Text('Serial: ${it['serial']}'),
                subtitle: Text('Device: ${it['device']} · Expira: $expAt · '
                    'Usada: ${it['used'] == true ? 'Sí' : 'No'} · '
                    'Revocada: ${it['revoked'] == true ? 'Sí' : 'No'}'),
                trailing: IconButton(
                  icon: const Icon(Icons.block),
                  onPressed: () => _revoke(idx),
                  tooltip: 'Revocar',
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}