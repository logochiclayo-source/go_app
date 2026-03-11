import 'package:flutter/material.dart';
import 'attachment_service.dart';

class AttachmentPickerSheet extends StatelessWidget {
  final int tareaId;
  final VoidCallback? onAdded;

  const AttachmentPickerSheet({
    super.key,
    required this.tareaId,
    this.onAdded,
  });

  @override
  Widget build(BuildContext context) {
    final svc = AttachmentService();

    Future<void> _do(Future<dynamic> Function() fn) async {
      Navigator.pop(context); // cierra la hoja antes de abrir cámara/selector
      await fn();
      if (onAdded != null) onAdded!();
    }

    return SafeArea(
      child: Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera),
            title: const Text('Tomar foto (cámara)'),
            onTap: () => _do(() => svc.agregarDesdeCamara(tareaId)),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Elegir de galería'),
            onTap: () => _do(() => svc.agregarDesdeGaleria(tareaId)),
          ),
          ListTile(
            leading: const Icon(Icons.attach_file),
            title: const Text('Adjuntar documento'),
            onTap: () => _do(() => svc.agregarDesdeDocumento(tareaId)),
          ),
        ],
      ),
    );
  }
}