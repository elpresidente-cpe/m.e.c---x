import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../widgets/dash_card.dart';

class DashboardResults extends StatelessWidget {
  final double sensorAccuracy;
  final double conveyorResponse;
  final double activeTime;
  final double idleTime;
  final double errorTime;
  final double activeHoursToday;

  const DashboardResults({
    super.key,
    required this.sensorAccuracy,
    required this.conveyorResponse,
    required this.activeTime,
    required this.idleTime,
    required this.errorTime,
    required this.activeHoursToday,
  });

  Map<String, double> _activityPercentages() {
    final total = activeTime + idleTime + errorTime;

    if (total <= 0) {
      return {'active': 0, 'idle': 0, 'error': 0};
    }

    return {
      'active': (activeTime / total) * 100,
      'idle': (idleTime / total) * 100,
      'error': (errorTime / total) * 100,
    };
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'System Performance',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DashCard(
                  title: 'Sensor Accuracy',
                  value: '${sensorAccuracy.toInt()}%',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DashCard(
                  title: 'Conveyor Response',
                  value: '${conveyorResponse.toInt()}%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DashCard(
                  title: 'Active Time',
                  value: '${activeHoursToday.toStringAsFixed(1)}h',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DashCard(
                  title: 'Idle Time',
                  value: '${idleTime.toStringAsFixed(1)}h',
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'System Activity (Pie Chart)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          _buildPieChart(),
          const SizedBox(height: 10),
          _buildActivityLegend(),
        ],
      ),
    );
  }

  Widget _buildPieChart() {
    final p = _activityPercentages();

    return Center(
      child: SizedBox(
        width: 250,
        height: 250,
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: PieChart(
              PieChartData(
                sectionsSpace: 3,
                centerSpaceRadius: 40,
                sections: [
                  PieChartSectionData(
                    value: p['active']!,
                    color: Colors.greenAccent,
                    title: '${p['active']!.toStringAsFixed(0)}%',
                    radius: 60,
                    titleStyle: _pieTextStyle(),
                  ),
                  PieChartSectionData(
                    value: p['idle']!,
                    color: Colors.orangeAccent,
                    title: '${p['idle']!.toStringAsFixed(0)}%',
                    radius: 55,
                    titleStyle: _pieTextStyle(),
                  ),
                  PieChartSectionData(
                    value: p['error']!,
                    color: Colors.redAccent,
                    title: '${p['error']!.toStringAsFixed(0)}%',
                    radius: 50,
                    titleStyle: _pieTextStyle(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActivityLegend() {
    final p = _activityPercentages();

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _legendRow(
              color: Colors.greenAccent,
              label: 'Active',
              value: '${p['active']!.toStringAsFixed(1)}%',
            ),
            _legendRow(
              color: Colors.orangeAccent,
              label: 'Idle',
              value: '${p['idle']!.toStringAsFixed(1)}%',
            ),
            _legendRow(
              color: Colors.redAccent,
              label: 'Error',
              value: '${p['error']!.toStringAsFixed(1)}%',
            ),
          ],
        ),
      ),
    );
  }

  TextStyle _pieTextStyle() => const TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );
  // comment
  Widget _legendRow({
    required Color color,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(label),
        const SizedBox(width: 6),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
