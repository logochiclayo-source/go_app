import '../home/dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import '../../shared/constants.dart';
import '../../shared/utils.dart';
import '../../data/seed.dart';
import 'biometric_helper.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _pinCtrl = TextEditingController();
  bool _obscure = true;

  bool _hasPin = false;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;
  bool _loading = true;

  static const _kPinKey = 'auth.pin';
  static const _kBiometricEnabledKey = 'auth.biometric.enabled';

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final pin = prefs.getString(_kPinKey);
    final bioEnabled = prefs.getBool(_kBiometricEnabledKey) ?? false;
    final bioAvail = await BiometricHelper.isBiometricAvailable();

    setState(() {
      _hasPin = (pin != null && pin.isNotEmpty);
      _biometricEnabled = bioEnabled && bioAvail;
      _biometricAvailable = bioAvail;
      _loading = false;
    });
  }

  Future<void> _savePin() async {
    final pin = _pinCtrl.text.trim();
    if (pin.length < 4 || pin.length > 8) {
      _snack('El PIN debe tener entre 4 y 8 dígitos');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPinKey, pin);
    setState(() => _hasPin = true);
    _snack('PIN guardado. Ahora puedes acceder.');
  }

  Future<void> _loginWithPin() async {
    final pin = _pinCtrl.text.trim();
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kPinKey);
    if (saved == null || saved.isEmpty) {
      _snack('Primero configura tu PIN (primer uso).');
      return;
    }
    if (pin != saved) {
      _snack('PIN incorrecto');
      return;
    }
    await _onAuthenticated();
  }

  Future<void> _toggleBiometric(bool value) async {
    if (value) {
      // Solo podemos activar si el dispositivo tiene biometría
      if (!_biometricAvailable) {
        _snack('Tu dispositivo no tiene biometría disponible.');
        return;
      }
      // Requerimos PIN configurado para activar biometría
      if (!_hasPin) {
        _snack('Configura tu PIN antes de activar la biometría.');
        return;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kBiometricEnabledKey, value);
    setState(() => _biometricEnabled = value);
  }

  Future<void> _loginWithBiometric() async {
    if (!_biometricEnabled) {
      _snack('Activa biometría en esta pantalla (si tu equipo lo soporta).');
      return;
    }
    final ok = await BiometricHelper.authenticate(reason: 'Acceso a GO con huella/rostro');
    if (!ok) {
      _snack('No se pudo autenticar con biometría.');
      return;
    }
    await _onAuthenticated();
  }

  Future<void> _onAuthenticated() async {
    // Primer arranque: carga data inicial si hace falta
    await DataSeeder.seedIfEmpty();

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const DashboardScreen()),
    );
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Acceso')),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Text('Ingresa tu PIN (4–8 dígitos)'),
              const SizedBox(height: 12),
              TextField(
                controller: _pinCtrl,
                obscureText: _obscure,
                maxLength: 8,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                  ),
                  border: const OutlineInputBorder(),
                  hintText: _hasPin ? 'Tu PIN' : 'Crea un PIN',
                ),
              ),
              const SizedBox(height: 12),

              // Si no hay PIN, mostramos "Guardar PIN". Si ya hay, mostramos "Entrar".
              if (!_hasPin)
                ElevatedButton.icon(
                  onPressed: _savePin,
                  icon: const Icon(Icons.save),
                  label: const Text('Guardar PIN'),
                )
              else
                ElevatedButton.icon(
                  onPressed: _loginWithPin,
                  icon: const Icon(Icons.login),
                  label: const Text('Entrar'),
                ),

              const SizedBox(height: 8),

              // Biometría: solo mostramos el switch si el dispositivo lo soporta
              if (_biometricAvailable) ...[
                SwitchListTile.adaptive(
                  title: const Text('Activar biometría (huella/rostro)'),
                  value: _biometricEnabled,
                  onChanged: _toggleBiometric,
                  subtitle: const Text('Puedes usar biometría para ingresar más rápido'),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _loginWithBiometric,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Usar biometría'),
                ),
              ],

              const Spacer(),

              // Pie de página: tips y modo ahorro (lo activaremos en Settings luego)
              Text(
                'Consejo: podrás activar “Modo ahorro” y “Modo oscuro” en Ajustes.',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
