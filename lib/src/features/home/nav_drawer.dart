// lib/src/features/home/nav_drawer.dart
import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import '../auth/login_screen.dart';
import '../productivity/productivity_screen.dart';
import '../settings/settings_screen.dart';
import '../settings/access_control.dart'; // Admin

class NavDrawer extends StatelessWidget {
  const NavDrawer({super.key});

  void _go(BuildContext context, Widget screen) {
    Navigator.pop(context); // cierra drawer
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              child: Text('GO — Menú', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard),
              title: const Text('Panel'),
              onTap: () => _go(context, const DashboardScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.query_stats),
              title: const Text('Productividad'),
              onTap: () => _go(context, const ProductivityScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Ajustes'),
              onTap: () => _go(context, const SettingsScreen()),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.admin_panel_settings),
              title: const Text('Control de acceso (Admin)'),
              onTap: () => _go(context, const AccessControlScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Cerrar sesión'),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}