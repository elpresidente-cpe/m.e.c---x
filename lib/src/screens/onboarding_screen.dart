import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/supabase_service.dart';
import '../services/notifications_service.dart';
import 'dashboard/dashboard_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pc = PageController();
  final TextEditingController _machineIdController = TextEditingController();
  int _pageIndex = 0;
  bool _isChecking = false;

  String? latestDeviceId; // debug variable

  @override
  void initState() {
    super.initState();
    _fetchLatestDeviceId();

    // Autofocus the Machine ID field if navigating here from logout
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _machineIdController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _machineIdController.text.length,
      );
    });
  }

  Future<void> _fetchLatestDeviceId() async {
    final supabaseService = SupabaseService(
      notificationService: NotificationService(),
    );
    try {
      final id = await supabaseService.fetchLatestDeviceId();
      setState(() {
        latestDeviceId = id;
      });
    } catch (e) {
      debugPrint('Failed to fetch latest device: $e');
    }
  }

  @override
  void dispose() {
    _pc.dispose();
    _machineIdController.dispose();
    super.dispose();
  }

  Future<void> _saveMachineId() async {
    final id = _machineIdController.text.trim();
    if (id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a machine identifier')),
      );
      return;
    }

    setState(() {
      _isChecking = true;
    });

    final supabaseService = SupabaseService(
      notificationService: NotificationService(),
    );

    try {
      final isValid = await supabaseService.validateDeviceId(id);

      if (isValid) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('device_id', id);

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid machine ID. Access denied.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error validating machine ID. Try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isChecking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pc,
                onPageChanged: (i) => setState(() => _pageIndex = i),
                children: [
                  const Center(
                    child: Text(
                      'Welcome\nThesis Machine Monitor',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Center(
                    child: Text(
                      'Real-time status and alerts',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (latestDeviceId != null)
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            'Latest device: $latestDeviceId',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.blueAccent,
                            ),
                          ),
                        ),
                      _buildMachineIdInput(),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: ElevatedButton(
                onPressed: _isChecking
                    ? null
                    : _pageIndex == 2
                    ? _saveMachineId
                    : () => _pc.nextPage(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeInOut,
                      ),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: Center(
                    child: _isChecking
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(_pageIndex == 2 ? 'Get Started' : 'Next'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMachineIdInput() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Enter Machine Identifier',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _machineIdController,
            decoration: const InputDecoration(
              labelText: 'Unique Machine ID',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'This ID is required to connect your app to the machine.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
