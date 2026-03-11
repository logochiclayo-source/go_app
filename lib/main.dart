import 'package:flutter/material.dart';
import 'src/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Aquí podríamos inicializar almacenamiento seguro / preferencias / notificaciones
  runApp(const GoApp());
}