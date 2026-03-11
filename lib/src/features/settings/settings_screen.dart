import 'package:flutter/material.dart';
import 'settings_metrics.dart';
import 'settings_alerts.dart';
import 'settings_whatsapp.dart';
import 'settings_voice.dart';
import 'settings_system.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajustes'),
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.percent), text: 'Métricas'),
            Tab(icon: Icon(Icons.notifications_active), text: 'Alertas'),
            Tab(icon: Icon(Icons.whatsapp), text: 'WhatsApp'),
            Tab(icon: Icon(Icons.mic), text: 'Voz'),
            Tab(icon: Icon(Icons.settings_suggest), text: 'Sistema'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: const [
          SettingsMetrics(),
          SettingsAlerts(),
          SettingsWhatsApp(),
          SettingsVoice(),
          SettingsSystem(),
        ],
      ),
    );
  }
}