# aiRust Mobile App

A Flutter-based mobile application for the aiRust cybersecurity agent. Access your security monitoring and threat response system directly from your Android or iOS device.

## Features

- **Home Screen**: Configure backend API connection and check system status
- **Threats Screen**: View detected threats with severity levels and recommendations
- **Chat Screen**: Interact with aiRust conversational AI for security commands
- **Audit Screen**: Review complete audit logs of all security actions

## Prerequisites

- Flutter 3.0+ (https://flutter.dev/docs/get-started/install)
- A running aiRust backend server
- Android SDK (for Android builds) or Xcode (for iOS builds)

## Getting Started

### 1. Install Dependencies

```bash
cd mobile_app
flutter pub get
```

### 2. Configure Backend Connection

The app defaults to `http://10.0.2.2:3000` (Android emulator).

For a physical device, update the URL in the Home screen to your PC's LAN IP:
- Find your PC's local IP: `ipconfig` on Windows or `ifconfig` on macOS/Linux
- Example: `http://192.168.1.100:3000`

### 3. Run on Emulator or Device

```bash
# List available devices
flutter devices

# Run on emulator
flutter run

# Run on physical device
flutter run -d <device_id>
```

## Usage

### Home Screen
1. Enter your backend API URL
2. Click "Check" to verify connection (should show green indicator)
3. Review system status

### Threats Screen
1. View all detected threats with severity indicators
2. Pull-to-refresh to get latest threats
3. Each threat shows description and recommended action

### Chat Screen
1. Type security commands in the input field
2. Examples:
   - "Scan my system for threats"
   - "Block IP 192.168.1.100"
   - "What's the threat level?"
   - "Show recommendations"
3. aiRust responds with suggestions and actions

### Audit Screen
1. View all recorded security actions
2. See timestamp, status, and details
3. Pull-to-refresh for latest logs

## Building APK/IPA

### Android APK

```bash
flutter build apk --release
```

Output: `build/app/outputs/apk/release/app-release.apk`

### iOS App

```bash
flutter build ios --release
```

Output: `build/ios/ipa/`

## Configuration

### API Service (`lib/services/api_service.dart`)

The `ApiService` class handles all backend communication:

- `setBaseUrl(url)` - Change backend URL
- `checkHealth()` - Verify backend connection
- `getThreats()` - Fetch detected threats
- `sendMessage(text)` - Send chat message
- `getAuditLogs()` - Fetch audit logs
- `authorizeAction(id)` - Approve security action

### Screens

**Home Screen** (`lib/screens/home_screen.dart`)
- URL configuration
- Connection status
- Getting started guide
- System statistics

**Threats Screen** (`lib/screens/threats_screen.dart`)
- Real-time threat display
- Severity color coding
- Auto-refresh support

**Chat Screen** (`lib/screens/chat_screen.dart`)
- Message input/output
- Conversation history
- Loading indicators

**Audit Screen** (`lib/screens/audit_screen.dart`)
- Complete action log
- Status indicators
- Timestamp tracking

## Troubleshooting

### Backend Not Connecting

1. Ensure backend is running: `cargo run --release` in backend folder
2. Check your API URL matches your PC's actual IP
3. For Android emulator, use: `http://10.0.2.2:3000`
4. For physical device, use: `http://[YOUR_PC_IP]:3000`
5. Verify firewall isn't blocking port 3000

### Build Issues

```bash
# Clean build
flutter clean
flutter pub get
flutter run

# Check SDK setup
flutter doctor
```

### Connection Timeout

- Ensure backend is running
- Check network connectivity
- Verify API URL is correct
- Try "Check" button to test connection

## Architecture

```
lib/
├── main.dart              # App entry + navigation
├── services/
│   └── api_service.dart   # Backend API client
├── screens/
│   ├── home_screen.dart       # Home/setup
│   ├── threats_screen.dart    # Threat display
│   ├── chat_screen.dart       # AI chat
│   └── audit_screen.dart      # Audit logs
└── models/                # Data models (expandable)
```

## Development

### Hot Reload

```bash
flutter run
# Then press 'r' in terminal for hot reload
```

### Debug Logging

Add to `api_service.dart` for debugging:
```dart
print('API Request: $_baseUrl$endpoint');
print('Response: ${response.body}');
```

### Adding New Screens

1. Create file in `lib/screens/`
2. Add to navigation in `main.dart` (MainScreen)
3. Add BottomNavigationBarItem

## Performance Notes

- Threats and audit logs are fetched on-demand
- Use RefreshIndicator to reload data
- API timeouts set to 10 seconds
- Connection check cached until manual refresh

## Security Notes

- Backend URL must be HTTPS in production
- Implement token authentication in API service
- Use app-specific auth tokens for mobile
- Review audit logs regularly
- Keep Flutter SDK updated

## Support

For issues or questions:
1. Check backend logs: `audit_logs/audit.log`
2. Review Flutter doctor: `flutter doctor`
3. Check API service connection
4. Review platform-specific logs (Android logcat, iOS console)
