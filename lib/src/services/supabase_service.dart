// File: supabase_service.dart
import 'dart:developer';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart'; // add this line
import 'notifications_service.dart';

typedef SupabaseDataHandler = void Function(Map<String, dynamic> data);

class SupabaseService {
  final NotificationService notificationService;
  SupabaseDataHandler? onData;
  int? _lastNotifiedPercent;
  DateTime? _lastNotifiedRecordTime;

  final SupabaseClient _client;

  // Supabase URL and anon key
  static const String supabaseUrl = 'https://tzfrmkhzpbajxoodpffu.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InR6ZnJta2h6cGJhanhvb2RwZmZ1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjU5OTcxMTIsImV4cCI6MjA4MTU3MzExMn0.fjK6fIVZF3bqS2hDcJ4MEoHiuTO0UL5BpMOUrKasF34';

  SupabaseService({required this.notificationService})
    : _client = SupabaseClient(supabaseUrl, supabaseAnonKey);

  /// Fetch the latest device_id from telemetry
  Future<String?> fetchLatestDeviceId() async {
    try {
      final data = await _client
          .from('telemetry')
          .select('device_id')
          .order('recorded_at', ascending: false)
          .limit(1)
          .maybeSingle();
      return data != null ? data['device_id'] as String? : null;
    } catch (e) {
      log('Error fetching latest device_id: $e');
      return null;
    }
  }

  /// Fetch the latest machine data
  Future<Map<String, dynamic>?> fetchLatestData(String deviceId) async {
    try {
      final data = await _client
          .from('telemetry')
          .select(
            'bin_percent,is_active,recorded_at,sensor_accuracy,conveyor_response,active_time,idle_time,error_time,active_hours_today,machine_on',
          )
          .eq('device_id', deviceId)
          .order('recorded_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (data != null) {
        onData?.call(data);
      }

      return data; // <-- return the latest row
    } catch (e, st) {
      log('Error fetching data from Supabase: $e\n$st');
      return null;
    }
  }

  /// Subscribe to realtime Postgres changes
  void subscribeRealtime(String deviceId) {
    final channel = _client.channel('telemetry_$deviceId');

    void callback(payload) {
      final record = payload.newRecord;
      if (record != null) {
        onData?.call(record);
        _handleNotifications(record);
      }
    }

    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'telemetry',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'device_id',
            value: deviceId,
          ),
          callback: callback,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'telemetry',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'device_id',
            value: deviceId,
          ),
          callback: callback,
        )
        .subscribe();
  }

  void _handleNotifications(Map<String, dynamic> data) {
    final percentDouble = (data['bin_percent'] as num?)?.toDouble();
    final recordedAtStr = data['recorded_at'] as String?;

    if (percentDouble == null || recordedAtStr == null) return;

    final recordedAt = DateTime.tryParse(recordedAtStr);
    if (recordedAt == null) return;

    // 🚫 Ignore old or replayed records
    if (_lastNotifiedRecordTime != null &&
        !recordedAt.isAfter(_lastNotifiedRecordTime!)) {
      return;
    }

    final int percent = percentDouble.round();

    // Initialize baseline (no pop-up)
    if (_lastNotifiedPercent == null) {
      _lastNotifiedPercent = percent;
      _lastNotifiedRecordTime = recordedAt;
      return;
    }

    // === BIN ALMOST FULL (80%) ===
    if (_lastNotifiedPercent! < 80 && percent >= 80) {
      notificationService.showNotification(
        'Bin Almost Full',
        'Trash bin level reached $percent%.',
      );
    }

    // === BIN FULL (95%) ===
    if (_lastNotifiedPercent! < 95 && percent >= 95) {
      notificationService.showNotification(
        'Bin Full',
        'Immediate disposal required.',
      );
    }

    _lastNotifiedPercent = percent;
    _lastNotifiedRecordTime = recordedAt;
  }

  /// Validate if the device_id exists in Supabase
  Future<bool> validateDeviceId(String deviceId) async {
    try {
      final data = await _client
          .from('telemetry')
          .select('device_id')
          .eq('device_id', deviceId)
          .limit(1);

      log('Validation query result: $data');

      return data.isNotEmpty;
    } catch (e, st) {
      log('Error validating device_id: $e\n$st');
      return false;
    }
  }

  /// Test Supabase connection by fetching some telemetry rows
  Future<void> testConnection() async {
    try {
      final response = await _client.from('telemetry').select().limit(5);
      debugPrint('Supabase connected! Sample data: $response');
    } catch (e) {
      debugPrint('Supabase connection failed: $e');
    }
  }

  /// Virtual toggle
  Future<void> setMachineEnabled({
    required String deviceId,
    required bool enabled,
  }) async {
    try {
      await _client
          .from('telemetry')
          .update({'machine_on': enabled})
          .eq('device_id', deviceId);

      log('Machine enabled set to $enabled');
    } catch (e, st) {
      log('Error updating machine_enabled: $e\n$st');
    }
  }
}
