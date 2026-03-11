import 'package:flutter/material.dart';
import '../../data/models.dart';

class ChipImportancia extends StatelessWidget {
  final Importancia? importancia;
  const ChipImportancia({super.key, required this.importancia});

  @override
  Widget build(BuildContext context) {
    if (importancia == null) return const SizedBox.shrink();

    final map = {
      Importancia.alta: (Colors.red.shade700, 'ALTA'),
      Importancia.media: (Colors.orange.shade800, 'MEDIA'),
      Importancia.baja: (Colors.grey.shade700, 'BAJA'),
    };

    final (c, label) = map[importancia]!;
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: c.withOpacity(.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c),
      ),
      child: Text(label, style: TextStyle(color: c, fontWeight: FontWeight.w600)),
    );
  }
}