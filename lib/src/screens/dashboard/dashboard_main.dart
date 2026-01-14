import 'package:flutter/material.dart';
import '../../widgets/dash_card.dart';

class DashboardMain extends StatelessWidget {
  final double binFullness;
  final bool isMachineOn;
  final bool isActive;
  final ValueChanged<bool> onMachineToggle;
  final List<Map<String, dynamic>> notifications;
  final void Function(int, String) onNotificationAction;

  const DashboardMain({
    super.key,
    required this.binFullness,
    required this.isMachineOn,
    required this.isActive,
    required this.onMachineToggle,
    required this.notifications,
    required this.onNotificationAction,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ===== Header Row: Title + Toggle =====
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Machine Status',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.normal,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ===== Status Cards Row =====
          Row(
            children: [
              Expanded(
                child: DashCard(
                  title: 'Bin Level',
                  value: '${binFullness.toStringAsFixed(0)}%',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DashCard(
                  title: 'Conveyor Status',
                  value: isActive ? 'Active' : 'Idle',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ===== Alerts Section =====
          Text('Alerts', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          _buildAlertsSection(),

          const SizedBox(height: 20),
          Text('Logs', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          _buildLogsList(),
        ],
      ),
    );
  }

  Widget _buildAlertsSection() {
    // Only actionable alerts not yet done
    final actionable = notifications
        .where((n) => n['type'] == 'actionable' && n['status'] != 'done')
        .toList();

    if (actionable.isEmpty) {
      return const Center(child: Text('No actionable alerts.'));
    }

    return Column(
      children: actionable.map((n) {
        final displayStatus = n['status'] ?? 'not_yet';
        final group = n['group'] ?? n['title']; // fallback to title if no group

        return Card(
          elevation: 3,
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.orange,
                  ),
                  title: Text(n['title'] ?? 'Unknown Alert'),
                  subtitle: Text(n['message'] ?? ''),
                  trailing: Text(
                    n['time'] ?? '',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
                Row(
                  children: [
                    ElevatedButton.icon(
                      icon: const Icon(Icons.check),
                      label: const Text('Done'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                      onPressed: displayStatus == 'done'
                          ? null
                          : () {
                              // Mark all alerts in the same group as done
                              final indexesToUpdate = notifications
                                  .asMap()
                                  .entries
                                  .where(
                                    (e) =>
                                        (e.value['group'] ??
                                            e.value['title']) ==
                                        group,
                                  )
                                  .map((e) => e.key)
                                  .toList();

                              for (var idx in indexesToUpdate) {
                                onNotificationAction(idx, 'done');
                              }
                            },
                    ),
                    const SizedBox(width: 8),
                    // Not Yet button always disabled
                    OutlinedButton.icon(
                      icon: const Icon(Icons.pause_circle_outline),
                      label: const Text('Not Yet'),
                      onPressed: null,
                    ),
                    const Spacer(),
                    Text(
                      displayStatus == 'done' ? 'Completed' : 'Pending ⏳',
                      style: TextStyle(
                        color: displayStatus == 'done'
                            ? Colors.green
                            : Colors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLogsList() {
    final logs = notifications.where((n) => n['status'] == 'done').toList();

    if (logs.isEmpty) {
      return const Center(child: Text('No logs available.'));
    }

    return Column(
      children: [
        // ===== Table Header =====
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: const [
              SizedBox(width: 30, child: Text('#', style: _headerStyle)),
              Expanded(flex: 3, child: Text('Alert Info', style: _headerStyle)),
              Expanded(flex: 2, child: Text('Remarks', style: _headerStyle)),
              Expanded(flex: 2, child: Text('Timestamp', style: _headerStyle)),
            ],
          ),
        ),
        const SizedBox(height: 6),

        // ===== Table Rows =====
        ...logs.asMap().entries.map((entry) {
          final index = entry.key + 1;
          final log = entry.value;

          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 30,
                  child: Text(index.toString(), style: _rowStyle),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    log['title'] ?? '-',
                    style: _rowStyle,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Completed',
                    style: _rowStyle.copyWith(color: Colors.green),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    log['time_done'] ?? log['time'] ?? '-',
                    style: _rowStyle,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

const _headerStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.bold);

const _rowStyle = TextStyle(fontSize: 12);
