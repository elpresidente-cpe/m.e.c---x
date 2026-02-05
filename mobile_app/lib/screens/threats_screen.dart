import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';

class ThreatsScreen extends StatefulWidget {
  const ThreatsScreen({super.key});

  @override
  State<ThreatsScreen> createState() => _ThreatsScreenState();
}

class _ThreatsScreenState extends State<ThreatsScreen> {
  late Future<List<dynamic>> _threatsFuture;

  @override
  void initState() {
    super.initState();
    _loadThreats();
  }

  void _loadThreats() {
    final apiService = context.read<ApiService>();
    _threatsFuture = apiService.getThreats();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        setState(() => _loadThreats());
      },
      child: Consumer<ApiService>(
        builder: (context, apiService, _) {
          return FutureBuilder<List<dynamic>>(
            future: _threatsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!apiService.isConnected) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.cloud_off, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      const Text('Backend not connected'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          apiService.checkHealth();
                          _loadThreats();
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              final threats = snapshot.data ?? [];

              if (threats.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 64,
                        color: Colors.green,
                      ),
                      const SizedBox(height: 16),
                      const Text('No threats detected'),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() => _loadThreats());
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Refresh'),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: threats.length,
                itemBuilder: (context, index) {
                  final threat = threats[index];
                  final severity = threat['severity']?.toString() ?? 'MEDIUM';
                  final Color color = _getSeverityColor(severity);

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: color,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  threat['title'] ?? 'Unknown Threat',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(color: color),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            threat['description'] ?? '',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (threat['recommendation'] != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'Recommendation: ${threat['recommendation']}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(fontStyle: FontStyle.italic),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toUpperCase()) {
      case 'CRITICAL':
        return Colors.red;
      case 'HIGH':
        return Colors.orange;
      case 'MEDIUM':
        return Colors.yellow;
      case 'LOW':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }
}
