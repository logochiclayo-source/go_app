import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';

class AccessTokenHelper {
  static const _kMaster = 'ac.master.key';
  static const _kIssued = 'ac.issued.list';
  static const _kMyDevice = 'ac.my.device.id';
  static const _kMyRole = 'ac.my.role';
  static const _kMyActive = 'ac.my.active.token'; // token usado (para revocación posterior)

  /// Simula un DeviceID local (en v2 se puede mejorar con info de hardware + salt)
  static Future<String> ensureLocalDeviceId() async {
    final p = await SharedPreferences.getInstance();
    var id = p.getString(_kMyDevice);
    if (id != null && id.isNotEmpty) return id;
    final seed = DateTime.now().microsecondsSinceEpoch.toString();
    id = sha256.convert(utf8.encode('DEV_$seed')).toString().substring(0, 12).toUpperCase();
    await p.setString(_kMyDevice, id);
    return id;
  }

  /// Activa un token base64Url emitido por Admin (validación local en v1).
  /// Retorna true si activó; false si firma inválida, expirado, revocado o usado.
  static Future<bool> activate(String token) async {
    final p = await SharedPreferences.getInstance();
    final master = p.getString(_kMaster);
    if (master == null) return false;

    try {
      final decoded = utf8.decode(base64Url.decode(token));
      final parts = decoded.split('.');
      if (parts.length != 2) return false;
      final payload = parts[0];
      final sig = parts[1];

      final calc = Hmac(sha256, utf8.encode(master)).convert(utf8.encode(payload)).toString();
      if (calc != sig) return false;

      final data = json.decode(payload);
      final serial = data['serial'] as String;
      final device = data['device'] as String;
      final role = data['role'] as String;
      final exp = DateTime.fromMillisecondsSinceEpoch(data['exp'] as int);
      final usages = data['usages'] as int;

      // device binding
      final myDevice = await ensureLocalDeviceId();
      if (myDevice != device) return false;

      if (DateTime.now().isAfter(exp)) return false;

      // Buscar en emitidos
      final listStr = p.getString(_kIssued);
      if (listStr == null) return false;
      final issued = List<Map<String, dynamic>>.from(json.decode(listStr));
      final idx = issued.indexWhere((e) => e['serial'] == serial && e['device'] == device);
      if (idx < 0) return false;

      final it = issued[idx];
      if (it['revoked'] == true) return false;
      if (it['used'] == true) return false;
      if (usages != 1) return false; // v1: solo uso único

      // Marca usada
      it['used'] = true;
      issued[idx] = it;
      await p.setString(_kIssued, json.encode(issued));

      // Guarda rol y token activo
      await p.setString(_kMyRole, role);
      await p.setString(_kMyActive, token);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Verifica si este dispositivo tiene un rol activo (p.ej. 'responsable').
  static Future<String?> currentRole() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kMyRole);
  }
}