import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../wa/whatsapp_template.dart';

class SettingsWhatsApp extends StatefulWidget {
  const SettingsWhatsApp({super.key});

  @override
  State<SettingsWhatsApp> createState() => _SettingsWhatsAppState();
}

class _SettingsWhatsAppState extends State<SettingsWhatsApp> {
  final _tplCtrl = TextEditingController();
  bool _addAlta = false;
  bool _addPct = false;
  bool _addComm = false;
  bool _orderImp = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final m = await WhatsAppTemplateManager.load();
    setState(() {
      _tplCtrl.text = m.template;
      _addAlta = m.incluirEtiquetaAlta;
      _addPct = m.incluirPorcentaje;
      _addComm = m.incluirComentario;
      _orderImp = m.ordenarPorImportancia;
      _loading = false;
    });
  }

  Future<void> _save() async {
    final m = await WhatsAppTemplateManager.load();
    m.template = _tplCtrl.text;
    m.incluirEtiquetaAlta = _addAlta;
    m.incluirPorcentaje = _addPct;
    m.incluirComentario = _addComm;
    m.ordenarPorImportancia = _orderImp;
    await m.save();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Plantilla guardada.')));
  }

  @override
  void dispose() {
    _tplCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Plantilla de mensaje (tokens: {Nombre}, {TotalPendientes}, {ConPlazo}, {SinPlazo}, {Listado})'),
        const SizedBox(height: 8),
        TextField(
          controller: _tplCtrl,
          maxLines: 10,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Escribe tu plantilla...',
          ),
        ),
        const SizedBox(height: 12),
        SwitchListTile.adaptive(
          value: _addAlta,
          onChanged: (v) => setState(() => _addAlta = v),
          title: const Text('Añadir etiqueta [ALTA] a tareas con Importancia ALTA'),
        ),
        SwitchListTile.adaptive(
          value: _addPct,
          onChanged: (v) => setState(() => _addPct = v),
          title: const Text('Incluir % Avance (si existe)'),
        ),
        SwitchListTile.adaptive(
          value: _addComm,
          onChanged: (v) => setState(() => _addComm = v),
          title: const Text('Incluir último comentario (si existe)'),
        ),
        SwitchListTile.adaptive(
          value: _orderImp,
          onChanged: (v) => setState(() => _orderImp = v),
          title: const Text('Ordenar listado por Importancia → Plazo'),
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
}