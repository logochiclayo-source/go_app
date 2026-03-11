import 'package:flutter/material.dart';

class KpiCard extends StatelessWidget {
  final String titulo;
  final int valor;
  final Color color;

  const KpiCard({
    super.key,
    required this.titulo,
    required this.valor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cBg = color.withOpacity(.08);
    final cBorder = color.withOpacity(.40);

    return Container(
      width: 160,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(
            '$valor',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }
}