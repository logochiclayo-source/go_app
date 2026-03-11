import 'package:flutter/material.dart';
import '../tasks/task_service.dart';
import 'productivity_service.dart';
import 'charts.dart';

class ProductivityScreen extends StatefulWidget {
  const ProductivityScreen({super.key});

  @override
  State<ProductivityScreen> createState() => _ProductivityScreenState();
}

class _ProductivityScreenState extends State<ProductivityScreen> {
  final svc = TaskService();
  late final ProductivityService psvc = ProductivityService(svc);
  bool _loading = true;
  List<ProductivityRow> _rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await psvc.compute();
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Productividad')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Productividad'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(height: 220, child: ProdBarChart(data: _rows)),
          const SizedBox(height: 16),
          const Text('Resumen por responsable', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Card(
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Responsable')),
                DataColumn(label: Text('BAP')),
                DataColumn(label: Text('ECP')),
                DataColumn(label: Text('Prod %')),
                DataColumn(label: Text('Cerradas')),
                DataColumn(label: Text('Pend.')),
              ],
              rows: _rows.map((r) => DataRow(cells: [
                DataCell(Text(r.responsableNombre, overflow: TextOverflow.ellipsis)),
                DataCell(Text(r.bap.toStringAsFixed(2))),
                DataCell(Text(r.ecp.toStringAsFixed(2))),
                DataCell(Text(r.productividad.toStringAsFixed(1))),
                DataCell(Text('${r.cerradas}')),
                DataCell(Text('${r.pendientes}')),
              ])).toList(),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}