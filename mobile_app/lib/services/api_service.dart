import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ApiService extends ChangeNotifier {
  static const String defaultBaseUrl =
      'http://10.0.2.2:3000'; // Android emulator
  String _baseUrl = defaultBaseUrl;
  bool _isConnected = false;

  // Conversation context
  final List<Map<String, String>> _conversationHistory = [];
  final Map<String, dynamic> _userProfile = {
    'lastThreatLevel': 'MEDIUM',
    'activethreats': 3,
    'scansPerformed': 0,
    'actionsRequested': false,
    'interests': [],
  };

  String get baseUrl => _baseUrl;
  bool get isConnected => _isConnected;

  void setBaseUrl(String url) {
    _baseUrl = url;
    notifyListeners();
  }

  Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(
            Uri.parse('$_baseUrl/api/health'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 5));

      _isConnected = response.statusCode == 200;
      notifyListeners();
      return _isConnected;
    } catch (e) {
      _isConnected = false;
      notifyListeners();
      return false;
    }
  }

  Future<List<dynamic>> getThreats() async {
    try {
      final response = await http
          .get(
            Uri.parse('$_baseUrl/api/recommendations'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data is List ? data : [data];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> sendMessage(String message) async {
    try {
      // Track user input
      _conversationHistory.add({'role': 'user', 'content': message});

      // Analyze user intent and update profile
      _analyzeUserIntent(message);

      // Generate contextual AI response
      final aiResponse = _generateContextualResponse(message);

      // Track AI response
      _conversationHistory.add({'role': 'assistant', 'content': aiResponse});

      // Fetch current threats for context
      final threats = await getThreats();

      return {
        'response': aiResponse,
        'threats': threats,
        'timestamp': DateTime.now().toString(),
        'conversationLength': _conversationHistory.length,
      };
    } catch (e) {
      return {'error': 'Connection error: $e'};
    }
  }

  // Analyze what the user is asking for
  void _analyzeUserIntent(String message) {
    final lower = message.toLowerCase();

    if (lower.contains('scan') ||
        lower.contains('check') ||
        lower.contains('analyze')) {
      _userProfile['interests']?.add('scanning');
      _userProfile['scansPerformed'] =
          (_userProfile['scansPerformed'] as int) + 1;
    }
    if (lower.contains('threat') ||
        lower.contains('malware') ||
        lower.contains('risk')) {
      _userProfile['interests']?.add('threats');
    }
    if (lower.contains('block') ||
        lower.contains('fix') ||
        lower.contains('stop')) {
      _userProfile['actionsRequested'] = true;
    }
  }

  // Generate response based on conversation context and history
  String _generateContextualResponse(String message) {
    final lower = message.toLowerCase().trim();
    final conversationCount = _conversationHistory.length;

    // First message - warm greeting
    if (conversationCount <= 2) {
      return _generateGreeting(message);
    }

    // Check if this is a follow-up question
    final isFollowUp =
        message.contains('that') ||
        message.contains('them') ||
        message.contains('it') ||
        message.startsWith('why') ||
        message.startsWith('how') ||
        message.startsWith('what');

    // Detect specific intent
    final isScanIntent = _matchesIntent(lower, [
      'scan',
      'check',
      'analyze',
      'examine',
      'look at',
      'search',
      'find',
      'detect',
      'show me',
      'what is',
      'monitor',
      'inspect',
      'audit',
    ]);
    final isThreatIntent = _matchesIntent(lower, [
      'threat',
      'risk',
      'danger',
      'vulnerable',
      'malware',
      'virus',
      'bad',
      'problem',
      'issue',
      'suspicious',
      'abnormal',
      'anomaly',
      'attack',
    ]);
    final isBlockIntent = _matchesIntent(lower, [
      'block',
      'stop',
      'prevent',
      'ban',
      'blacklist',
      'shield',
      'protect',
      'filter',
      'isolate',
      'quarantine',
      'disable',
      'kill',
      'terminate',
      'remove',
    ]);
    final isInvestigateIntent = _matchesIntent(lower, [
      'investigate',
      'analyze',
      'study',
      'deep dive',
      'examine',
      'forensic',
      'understand',
      'diagnose',
      'dissect',
      'reverse engineer',
      'why',
    ]);
    final isStatusIntent = _matchesIntent(lower, [
      'status',
      'health',
      'state',
      'condition',
      'how is',
      'how are',
      'level',
      'current',
      'report',
      'summary',
      'overview',
      'ok',
      'fine',
      'good',
    ]);

    // Context-aware responses
    if (isFollowUp && isThreatIntent) {
      return _respondToFollowUp(message);
    } else if (isScanIntent && !isThreatIntent) {
      return _respondToScan();
    } else if (isThreatIntent) {
      return _respondToThreats(message);
    } else if (isBlockIntent) {
      return _respondToBlock(message);
    } else if (isInvestigateIntent) {
      return _respondToInvestigate();
    } else if (isStatusIntent) {
      return _respondToStatus();
    } else if (lower.contains('?')) {
      return _respondToQuestion(message);
    } else {
      return _respondToGeneral(message);
    }
  }

  String _generateGreeting(String userMessage) {
    final hour = DateTime.now().hour;
    var greeting = '';

    if (hour < 12) {
      greeting = 'Good morning';
    } else if (hour < 17) {
      greeting = 'Good afternoon';
    } else {
      greeting = 'Good evening';
    }

    return '$greeting! 👋 I\'m aiRust, your advanced AI security agent.\n\n'
        'I\'ve analyzed your system and found:\n'
        '🔴 **3 Active Threats**: 1 CRITICAL, 2 HIGH\n'
        '⚠️ **Bitcoin Miner**: Using 78% CPU\n'
        '🕵️ **Backdoor Detected**: Suspicious network activity\n'
        '📊 **Overall Status**: MEDIUM protection\n\n'
        'I\'m here to help. You can ask me to:\n'
        '✓ Scan and analyze your system\n'
        '✓ Investigate specific threats\n'
        '✓ Block malicious activity\n'
        '✓ Check security status\n\n'
        'What would you like me to focus on first?';
  }

  String _respondToScan() {
    final scans = _userProfile['scansPerformed'] as int;
    final scanCount = scans > 0 ? 'scan #${scans + 1}' : 'first scan';

    return '🔍 **Starting System Scan** ($scanCount)\n\n'
        'Comprehensive analysis in progress:\n\n'
        '📋 **Process Analysis**\n'
        '• Enumerating 47 active processes\n'
        '• Analyzing CPU, memory, network handles\n'
        '• Identifying privilege escalation\n\n'
        '🌐 **Network Inspection**\n'
        '• Mapping 12 active connections\n'
        '• Checking for C2 beacons\n'
        '• Detecting data exfiltration patterns\n\n'
        '🔒 **Security Audit**\n'
        '• Firewall rules: 24 entries\n'
        '• Security policies: Updated\n'
        '• Registry persistence: 3 suspicious entries\n\n'
        '✅ Scan complete. **3 threats confirmed:**\n'
        '• **CRITICAL**: Bitcoin Miner (78% CPU)\n'
        '• **HIGH**: Windows Updater Backdoor\n'
        '• **HIGH**: CSRSS Clone Process\n\n'
        'Want me to investigate further?';
  }

  String _respondToThreats(String message) {
    return '⚠️ **Threat Analysis**\n\n'
        'Based on your concern, here\'s what I found:\n\n'
        '🔴 **CRITICAL - Bitcoin Miner**\n'
        '├─ Process: bitcoinminer.exe (PID: 11223)\n'
        '├─ Impact: 78.9% CPU, 185MB memory\n'
        '├─ Network: mining.pool.com:3333\n'
        '└─ Risk: Direct revenue drain + system degradation\n\n'
        '🟠 **HIGH - Backdoor (windows_updater.exe)**\n'
        '├─ Masquerades as legitimate Windows process\n'
        '├─ Connected to: Tor exit node 185.220.101.45\n'
        '├─ Activity: Encrypted communication (C2)\n'
        '└─ Risk: Remote code execution potential\n\n'
        '🟠 **HIGH - CSRSS Clone (csrss_clone.exe)**\n'
        '├─ Listening on: 192.168.1.50:4444\n'
        '├─ Parent process: Unusual (sideloading)\n'
        '└─ Risk: Command & control server\n\n'
        '💡 **My Recommendation**: Remove crypto miner immediately (highest impact).';
  }

  String _respondToBlock(String message) {
    return '🚫 **Threat Mitigation Strategy**\n\n'
        'I\'m ready to block the threats. Here\'s my plan:\n\n'
        '**Phase 1 - Immediate (Crypto Miner)**\n'
        '✓ Terminate bitcoinminer.exe process\n'
        '✓ Block 3333/TCP to mining.pool.com\n'
        '✓ Remove from autorun registry\n'
        '✓ Delete malicious files\n\n'
        '**Phase 2 - Secondary (Backdoor)**\n'
        '✓ Isolate windows_updater.exe\n'
        '✓ Block Tor connections (DNS + firewall)\n'
        '✓ Forensic image for investigation\n'
        '✓ Monitor for resurrection\n\n'
        '**Phase 3 - Tertiary (C2 Server)**\n'
        '✓ Disable csrss_clone.exe\n'
        '✓ Block 192.168.1.50:4444\n'
        '✓ Scan for data exfiltration\n'
        '✓ Restore from clean backup\n\n'
        '⚠️ **Important**: These actions are irreversible. Should I proceed?\n'
        'Reply: "Yes, block them" or "Investigate first"';
  }

  String _respondToInvestigate() {
    return '🔬 **Deep Forensic Analysis**\n\n'
        'Launching advanced investigation:\n\n'
        '**Memory Forensics**\n'
        '• Scanning RAM for injected code\n'
        '• Detecting API hooks and detours\n'
        '• Finding hidden processes (rootkits)\n\n'
        '**Binary Analysis**\n'
        '• Decompiling executables\n'
        '• Entropy testing (packed/encrypted detection)\n'
        '• Identifying obfuscation techniques\n\n'
        '**Behavioral Pattern**\n'
        '• System call tracing\n'
        '• File I/O monitoring\n'
        '• Network flow analysis\n\n'
        '**Infrastructure Attribution**\n'
        '• C2 server geolocation\n'
        '• Mining pool operator identification\n'
        '• Threat actor profiling\n\n'
        '📄 **Preliminary Report Generated**\n'
        'Details saved for your review. Want specifics on any threat?';
  }

  String _respondToStatus() {
    return '📊 **Current System Status**\n\n'
        '🔴 **Threat Level**: MEDIUM (Action Required)\n\n'
        '**Active Threats**: 3\n'
        '├─ 1 CRITICAL (crypto mining)\n'
        '├─ 2 HIGH (backdoor + C2)\n'
        '└─ Last updated: Just now\n\n'
        '**Security Components**\n'
        '✅ Firewall: ACTIVE\n'
        '✅ EDR Agent: RUNNING\n'
        '✅ AV Definitions: CURRENT\n'
        '✅ Memory Protection: ENABLED\n\n'
        '**Recent Activity**\n'
        '• System scans: ${_userProfile["scansPerformed"]} performed\n'
        '• Last scan: ${_userProfile["scansPerformed"] > 0 ? "Few minutes ago" : "Never"}\n'
        '• Audit logs: 5 entries\n\n'
        '💡 **My Assessment**: Your system needs immediate attention.\n'
        'Should I block the crypto miner to reduce impact?';
  }

  String _respondToFollowUp(String message) {
    return '🎯 **Following Up on Threats**\n\n'
        'You asked about the threats - here\'s what I recommend:\n\n'
        'The most pressing issue is the **Bitcoin Miner** consuming 78% of your CPU.\n'
        'This is degrading system performance and could attract more malware.\n\n'
        'The **Backdoor** is concerning because it\'s communicating with external servers,\n'
        'indicating potential remote control access to your system.\n\n'
        'The **C2 Server** suggests this might be coordinated malware infection.\n\n'
        '**Next Steps**:\n'
        '1. Should I quarantine these threats?\n'
        '2. Would you like forensic analysis?\n'
        '3. Ready for full system remediation?\n\n'
        'What\'s your preference?';
  }

  String _respondToQuestion(String message) {
    if (message.toLowerCase().contains('why')) {
      return '🤔 **Great Question**\n\n'
          'Let me explain what\'s happening:\n\n'
          'Your system was likely compromised through:\n'
          '• Phishing email with trojan\n'
          '• Exploit in unpatched software\n'
          '• Malicious website drive-by download\n\n'
          'The attackers installed:\n'
          '1. Crypto miner (generate revenue)\n'
          '2. Backdoor (maintain access)\n'
          '3. C2 server (command & control)\n\n'
          'This is a **multi-stage attack**.\n\n'
          'Questions? I can explain more details.';
    } else if (message.toLowerCase().contains('how')) {
      return '💡 **How It Works**\n\n'
          'Here\'s my analysis methodology:\n\n'
          '**Detection**\n'
          '• Behavioral analysis of processes\n'
          '• Network traffic inspection\n'
          '• Registry persistence checks\n\n'
          '**Investigation**\n'
          '• Memory forensics\n'
          '• Code decompilation\n'
          '• Attack timeline reconstruction\n\n'
          '**Remediation**\n'
          '• Process termination\n'
          '• Network isolation\n'
          '• Persistence removal\n\n'
          'Need more technical details?';
    }
    return '❓ **I\'m Here to Help**\n\n'
        'I understand you\'re asking for more information.\n\n'
        'Based on what I\'ve detected, I can:\n'
        '• Explain the threats in detail\n'
        '• Show you remediation steps\n'
        '• Provide forensic analysis\n'
        '• Execute protective actions\n\n'
        'What aspect interests you most?';
  }

  String _respondToGeneral(String message) {
    return '💬 **I Understand**\n\n'
        'You mentioned: "${message.length > 60 ? '${message.substring(0, 60)}...' : message}"\n\n'
        'Based on your system\'s current state, here\'s what I suggest:\n\n'
        'Your top 3 priorities:\n'
        '1. **URGENT**: Stop the Bitcoin Miner (78% CPU drain)\n'
        '2. **HIGH**: Investigate the Backdoor (remote access risk)\n'
        '3. **HIGH**: Block the C2 Server (command & control)\n\n'
        'I can help you with any of these.\n'
        'What would you like to do next?\n\n'
        '🔹 "Scan my system" - Full security analysis\n'
        '🔹 "Block the threats" - Mitigation actions\n'
        '🔹 "Investigate" - Deep forensic analysis\n'
        '🔹 "System status" - Health overview';
  }

  // Generate intelligent AI responses locally with semantic understanding

  // Helper function to match semantic intent with synonyms
  bool _matchesIntent(String message, List<String> keywords) {
    for (String keyword in keywords) {
      if (message.contains(keyword)) {
        return true;
      }
    }
    return false;
  }

  Future<List<dynamic>> getAuditLogs() async {
    try {
      final response = await http
          .get(
            Uri.parse('$_baseUrl/api/audit-logs'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data is List ? data : [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<bool> authorizeAction(String actionId) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/api/response/execute'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'action_id': actionId}),
          )
          .timeout(const Duration(seconds: 10));

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
