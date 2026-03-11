import 'package:flutter/material.dart';

class DateQuickChooser extends StatelessWidget {
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  const DateQuickChooser({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hoy = DateTime(now.year, now.month, now.day);
    final manana = hoy.add(const Duration(days: 1));
    final mas7 = hoy.add(const Duration(days: 7));

    return Wrap(
      spacing: 8,
      children: [
        _chip(context, 'Hoy', () => onChanged(hoy)),
        _chip(context, 'Mañana', () => onChanged(manana)),
        _chip(context, '+7 días', () => onChanged(mas7)),
        ActionChip(
          label: const Text('Calendario'),
          avatar: const Icon(Icons.calendar_month, size: 18),
          onPressed: () async {
            final sel = await showDatePicker(
              context: context,
              initialDate: value ?? hoy,
              firstDate: DateTime(hoy.year - 1),
              lastDate: DateTime(hoy.year + 2),
              helpText: 'Selecciona fecha',
              cancelText: 'Cancelar',
              confirmText: 'Aceptar',
            );
            if (sel != null) onChanged(DateTime(sel.year, sel.month, sel.day));
          },
        ),
        if (value != null)
          ActionChip(
            label: const Text('Quitar fecha'),
            avatar: const Icon(Icons.close, size: 18),
            onPressed: () => onChanged(null),
          ),
      ],
    );
  }

  Widget _chip(BuildContext context, String label, VoidCallback onTap) {
    return ActionChip(
      label: Text(label),
      onPressed: onTap,
    );
  }
}