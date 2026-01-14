// File: lib/src/screens/dashboard/dashboard_screen.dart
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'dashboard_main.dart';
import 'dashboard_results.dart';
import '../onboarding_screen.dart';
import '../../services/notifications_service.dart';
import '../../services/supabase_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class MachineLogoutScreen extends StatelessWidget {
  const MachineLogoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = TextEditingController();

    return Scaffold(
      appBar: AppBar(title: const Text('Log Out Machine')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Enter Machine ID',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                await _logoutMachine(context);
              },
              child: const Text('Log Out'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _logoutMachine(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove('device_id');

  if (context.mounted) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      (route) => false,
    );
  }
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  bool isMachineOn = false;
  bool isActive = false;
  bool showRefreshMessage = false;

  final Map<String, DateTime> _lastAlertTimes = {};
  final Duration _alertCooldown = const Duration(minutes: 15);
  final Map<String, double> _lastValidSensorValues = {};
  final Map<String, DateTime> _lastSensorUpdateTimes = {};

  double? binFullness;
  double? sensorAccuracy;
  double? conveyorResponse;
  double? activeTime;
  double? idleTime;
  double? errorTime;
  double? activeHoursToday;

  final List<Map<String, dynamic>> notifications = [];
  final List<Map<String, String>> operationLogs = [];

  late SupabaseService supabaseService;
  late PageController _pageController;
  Timer? _pollingTimer;
  DateTime? _latestRecordTime;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
    _loadMachineState();
    _loadSavedLogs();
    initializeSupabase();
  }

  // Load saved toggle state
  Future<void> _loadMachineState() async {
    final prefs = await SharedPreferences.getInstance();
    final savedState = prefs.getBool('isMachineOn') ?? false;
    setState(() {
      isMachineOn = savedState;
    });
  }

  // Load saved notifications and operation logs
  Future<void> _loadSavedLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final savedNotifications = prefs.getString('notifications');
    final savedLogs = prefs.getString('operationLogs');

    if (savedNotifications != null) {
      final List<dynamic> decoded = jsonDecode(savedNotifications);
      notifications.clear();
      notifications.addAll(decoded.cast<Map<String, dynamic>>());
    }

    if (savedLogs != null) {
      final List<dynamic> decoded = jsonDecode(savedLogs);
      operationLogs.clear();
      operationLogs.addAll(decoded.cast<Map<String, String>>());
    }
  }

  // Save notifications and logs
  Future<void> _saveLogs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('notifications', jsonEncode(notifications));
    await prefs.setString('operationLogs', jsonEncode(operationLogs));
  }

  void initializeSupabase() async {
    supabaseService = SupabaseService(
      notificationService: NotificationService(),
    );
    supabaseService.onData = handleSupabaseData;

    final prefs = await SharedPreferences.getInstance();
    final deviceId = prefs.getString('device_id');
    if (deviceId == null) {
      return;
    }

    final latestData = await supabaseService.fetchLatestData(deviceId);
    if (latestData != null) {
      handleSupabaseData(latestData);
    }

    supabaseService.subscribeRealtime(deviceId);

    setState(() {
      binFullness = 0;
      sensorAccuracy = 0;
      conveyorResponse = 0;
      activeTime = 0;
      idleTime = 0;
      errorTime = 0;
      activeHoursToday = 0;
    });
  }

  Future<void> _refreshData() async {
    final prefs = await SharedPreferences.getInstance();
    final deviceId = prefs.getString('device_id');
    if (deviceId == null) {
      return;
    }

    final latestData = await supabaseService.fetchLatestData(deviceId);
    if (latestData != null) {
      handleSupabaseData(latestData);
    }

    if (!mounted) return;

    setState(() {
      showRefreshMessage = true;
    });

    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() {
          showRefreshMessage = false;
        });
      }
    });
  }

  void _addSensorAlert(String title, String message) {
    final now = DateTime.now().toLocal();

    final last = _lastAlertTimes[title];
    if (last != null && now.difference(last) < _alertCooldown) return;

    final alert = {
      'type': 'actionable',
      'title': title,
      'group': 'sensor',
      'message': message,
      'time': now.toString().split('.').first,
      'status': 'pending',
    };

    setState(() {
      notifications.insert(0, alert);
      operationLogs.insert(0, {
        'timestamp': alert['time'] ?? '',
        'entry': '$title — $message',
      });
      _lastAlertTimes[title] = now;
    });

    _saveLogs(); // persist logs
  }

  void handleSupabaseData(Map<String, dynamic> data) {
    final ajSensorKeys = data.keys
        .where((k) => k.startsWith('aj_sensor'))
        .toList();

    for (var key in ajSensorKeys) {
      final value = (data[key] as num?)?.toDouble() ?? 0;
      if (value == 0) {
        _addSensorAlert(
          'AJ Sensor Error',
          '$key returned zero. Sensor may be disconnected.',
        );
      }
    }

    final rawBin = (data['bin_percent'] as num?)?.toDouble() ?? 0;
    final recordedAtStr = data['recorded_at'] as String?;
    if (recordedAtStr == null) return;
    final recordedAt = DateTime.tryParse(recordedAtStr);
    if (recordedAt == null) return;
    if (_latestRecordTime != null && recordedAt.isBefore(_latestRecordTime!)) {
      return;
    }
    _latestRecordTime = recordedAt;

    for (var key in ajSensorKeys) {
      final value = (data[key] as num?)?.toDouble() ?? 0;
      final now = DateTime.now().toLocal();
      final lastValue = _lastValidSensorValues[key];
      final lastTime = _lastSensorUpdateTimes[key];

      if (lastValue != null && lastTime != null) {
        final diff = (value - lastValue).abs();
        final seconds = now.difference(lastTime).inSeconds;
        if (seconds <= 5 && diff >= 40) {
          _addSensorAlert(
            'Abnormal Sensor Reading',
            '$key jumped from ${lastValue.toInt()} to ${value.toInt()} in $seconds seconds.',
          );
        }
      }

      _lastValidSensorValues[key] = value;
      _lastSensorUpdateTimes[key] = now;
    }

    setState(() {
      isActive = data['is_active'] as bool? ?? false;
      binFullness = rawBin;
      sensorAccuracy = (data['sensor_accuracy'] as num?)?.toDouble() ?? 0;
      conveyorResponse = (data['conveyor_response'] as num?)?.toDouble() ?? 0;
      activeTime = (data['active_time'] as num?)?.toDouble() ?? 0;
      idleTime = (data['idle_time'] as num?)?.toDouble() ?? 0;
      errorTime = (data['error_time'] as num?)?.toDouble() ?? 0;
      activeHoursToday = (data['active_hours_today'] as num?)?.toDouble() ?? 0;
    });

    evaluateBinAlerts(rawBin);
    _saveLogs(); // persist after processing data
  }

  void evaluateBinAlerts(double binPercent) {
    final now = DateTime.now().toLocal();

    void addAlert(String title, String message) {
      final alert = {
        'type': 'actionable',
        'title': title,
        'group': 'bin',
        'message': message,
        'time': now.toString().split('.').first,
        'status': 'pending',
      };
      setState(() {
        notifications.insert(0, alert);
        operationLogs.insert(0, {
          'timestamp': now.toString().split('.').first,
          'entry': '${alert['title']} — ${alert['message']}',
        });
        _lastAlertTimes[title] = now;
      });

      _saveLogs();
    }

    if (binPercent >= 80) {
      final last = _lastAlertTimes['Bin Almost Full'];
      if (last == null || now.difference(last) >= _alertCooldown) {
        addAlert(
          'Bin Almost Full',
          'Trash bin level reached ${binPercent.toInt()}%.',
        );
      }
    }

    if (binPercent >= 95) {
      final last = _lastAlertTimes['Bin Full'];
      if (last == null || now.difference(last) >= _alertCooldown) {
        addAlert('Bin Full', 'Immediate disposal required.');
      }
    }
  }

  void handleNotificationAction(int index, String action, {String? group}) {
    setState(() {
      final now = DateTime.now().toLocal().toString().split('.').first;

      if (group != null) {
        for (var i = 0; i < notifications.length; i++) {
          final n = notifications[i];
          if ((n['group'] ?? n['title']) == group) {
            notifications[i]['status'] = action;
            operationLogs.insert(0, {
              'timestamp': now,
              'entry': '${n['title']} — marked Done.',
            });
          }
        }
      } else if (index >= 0 && index < notifications.length) {
        notifications[index]['status'] = action;
        final title = notifications[index]['title'] ?? 'Notification';
        operationLogs.insert(0, {
          'timestamp': now,
          'entry': "$title — marked ${action == 'done' ? 'Done' : 'Not Yet'}.",
        });
      }
    });

    _saveLogs(); // persist after action

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          group != null
              ? 'Marked all "$group" alerts as Done'
              : 'Marked "${notifications[index]['title']}" as ${action == 'done' ? 'Done' : 'Not Yet'}',
        ),
      ),
    );
  }

  Widget wrapScrollable(Widget page) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return RefreshIndicator(
          onRefresh: _refreshData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: page,
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _toggleMachine(bool value) async {
    setState(() {
      isMachineOn = value;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isMachineOn', value);

    final deviceId = prefs.getString('device_id');
    if (deviceId != null) {
      await supabaseService.setMachineEnabled(
        deviceId: deviceId,
        enabled: value,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardMain(
        isActive: isActive,
        binFullness: binFullness ?? 0,
        isMachineOn: isMachineOn,
        onMachineToggle: _toggleMachine,
        notifications: notifications,
        onNotificationAction: handleNotificationAction,
      ),
      DashboardResults(
        sensorAccuracy: sensorAccuracy ?? 0,
        conveyorResponse: conveyorResponse ?? 0,
        activeTime: activeTime ?? 0,
        idleTime: idleTime ?? 0,
        errorTime: errorTime ?? 0,
        activeHoursToday: activeHoursToday ?? 0,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('m.e.c - x'),
        centerTitle: true,
        leading: Padding(
          padding: const EdgeInsets.only(left: 32.0),
          child: Center(
            child: Transform.scale(
              scale: 0.8,
              child: Switch(
                value: isMachineOn,
                onChanged: _toggleMachine,
                activeThumbColor: Colors.green,
              ),
            ),
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              switch (value) {
                case 'logout':
                  {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MachineLogoutScreen(),
                      ),
                    );
                    break;
                  }
                case 'delete_logs':
                  {
                    setState(() {
                      notifications.clear();
                      operationLogs.clear();
                      _lastAlertTimes.clear();
                      _latestRecordTime = null;
                    });
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.remove('notifications');
                    await prefs.remove('operationLogs');
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'All data, alerts, and logs have been deleted.',
                          ),
                        ),
                      );
                    });
                    break;
                  }
                case 'about':
                  {
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('About'),
                        content: const Text(
                          'm.e.c - x\nDeveloper: Your Name\nVersion: 1.0',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    );
                    break;
                  }
                case 'user_manual':
                  {
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('User Manual'),
                        content: SingleChildScrollView(
                          child: const Text(
                            '1. Turn on the machine using the switch.\n'
                            '2. Monitor bin levels and alerts.\n'
                            '3. Clear logs if needed using the menu.\n'
                            '4. Refer to alerts for maintenance.\n'
                            '5. Follow safety precautions at all times.',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    );
                    break;
                  }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'logout', child: Text('Log Out Machine')),
              PopupMenuItem(value: 'delete_logs', child: Text('Delete Logs')),
              PopupMenuItem(value: 'about', child: Text('About')),
              PopupMenuItem(value: 'user_manual', child: Text('User Manual')),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _refreshData,
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              children: pages.map((page) => wrapScrollable(page)).toList(),
            ),
          ),
          if (showRefreshMessage)
            Positioned(
              bottom: 90,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Data refreshed',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        bottom: true,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedIndex = 0;
                  });
                  _pageController.animateToPage(
                    0,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _selectedIndex == 0 ? Colors.blue : Colors.grey[300],
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.dashboard,
                        color: _selectedIndex == 0
                            ? Colors.white
                            : Colors.black,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Main',
                        style: TextStyle(
                          color: _selectedIndex == 0
                              ? Colors.white
                              : Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedIndex = 1;
                  });
                  _pageController.animateToPage(
                    1,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _selectedIndex == 1 ? Colors.blue : Colors.grey[300],
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.show_chart,
                        color: _selectedIndex == 1
                            ? Colors.white
                            : Colors.black,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Results',
                        style: TextStyle(
                          color: _selectedIndex == 1
                              ? Colors.white
                              : Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
