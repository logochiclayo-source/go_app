import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'productivity_service.dart';

class ProdBarChart extends StatelessWidget {
  final List<ProductivityRow> data;
  const ProdBarChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final barGroups = <BarChartGroupData>[];
    for (var i = 0; i < data.length; i++) {
      final d = data[i];
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: d.productividad,
              color: Colors.teal,
              width: 16,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
          showingTooltipIndicators: [0],
        ),
      );
    }

    return BarChart(
      BarChartData(
        barGroups: barGroups,
        alignment: BarChartAlignment.spaceAround,
        maxY: 100,
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 32, interval: 20),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= data.length) return const SizedBox.shrink();
                final name = data[idx].responsableNombre.split(' ').first;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(name, style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
        gridData: FlGridData(show: true, horizontalInterval: 20),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            tooltipBgColor: Colors.black87,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final d = data[group.x.toInt()];
              return BarTooltipItem(
                '${d.responsableNombre}\nProd: ${d.productividad}%',
                const TextStyle(color: Colors.white),
              );
            },
          ),
        ),
      ),
    );
  }
}