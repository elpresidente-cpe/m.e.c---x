import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/services/supabase_service.dart';
import 'src/services/notifications_service.dart';
import 'src/screens/dashboard/dashboard_screen.dart';
import 'src/screens/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SupabaseService
  final supabaseService = SupabaseService(
    notificationService: NotificationService(),
  );

  await supabaseService.testConnection();

  final deviceData = await supabaseService.fetchLatestDeviceId();
  debugPrint('Fetched latest device ID: $deviceData');

  await supabaseService.testConnection().then((_) async {
    final prefs = await SharedPreferences.getInstance();
    debugPrint('SharedPreferences keys: ${prefs.getKeys()}');
  });

  await Supabase.initialize(
    url: SupabaseService.supabaseUrl,
    anonKey: SupabaseService.supabaseAnonKey,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  Future<bool> checkIfMachineRegistered() async {
    final prefs = await SharedPreferences.getInstance();
    final deviceId = prefs.getString('device_id');
    if (deviceId == null) return false;

    final supabaseService = SupabaseService(
      notificationService: NotificationService(),
    );
    final isValid = await supabaseService.validateDeviceId(deviceId);
    return isValid;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'm.e.c - x',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.green),
      home: FutureBuilder<bool>(
        future: checkIfMachineRegistered(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          return snapshot.data!
              ? const DashboardScreen()
              : const OnboardingScreen();
        },
      ),
    );
  }
}
