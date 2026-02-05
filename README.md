# 🔒 Rust Cybersecurity Assistant

A defensive-first, human-authorized cybersecurity analysis platform built entirely in Rust. Designed for security professionals, penetration testers, and academic research.

## ⚠️ Ethical Commitment

This tool is designed **strictly for**:
- ✅ Defensive security analysis
- ✅ Authorized penetration testing (with written permission)
- ✅ Academic and research purposes
- ✅ Blue team security operations

This tool will **never**:
- ❌ Execute actions without explicit human authorization
- ❌ Autonomously attack systems
- ❌ Operate outside approved scope
- ❌ Hide its actions or recommendations
- ❌ Replace human security judgment

## Core Features

- **Analysis Engine**: Log parsing, network analysis, configuration auditing
- **Recommendation System**: Risk scoring, remediation suggestions, attack simulation (lab-only)
- **Sandbox Execution**: Controlled, audited execution of approved actions
- **Complete Audit Trail**: Immutable logging of all actions and decisions
- **Role-Based Access Control**: User authorization and consent workflows
- **Professional Dashboard**: Real-time findings, compliance tracking, report generation

## System Architecture

See [ARCHITECTURE.md](ARCHITECTURE.md) for detailed system design, module breakdown, and safe design patterns.

## Project Structure

```
aiRust/
├── core/                  # Reusable analysis library
│   ├── src/
│   │   ├── models/        # Data structures (findings, vulnerabilities)
│   │   ├── analyzers/     # Analysis engines (log, network, config)
│   │   ├── recommendation_engine/
│   │   ├── sandbox/       # Safe execution framework
│   │   └── audit/         # Audit logging system
│
├── backend/               # REST API service (Axum)
│   ├── src/
│   │   ├── api/           # Endpoint handlers
│   │   ├── auth/          # Authorization and RBAC
│   │   ├── handlers/      # Business logic
│   │   └── middleware/    # Logging, auth, rate-limiting
│
├── mobile_app/            # Flutter mobile app (iOS/Android)
│   ├── lib/
│   │   ├── main.dart      # App entry point
│   │   ├── screens/       # UI screens
│   │   ├── services/      # API client
│   │   └── models/        # Data models
│   └── pubspec.yaml       # Flutter dependencies
│
├── ARCHITECTURE.md        # System design documentation
└── Cargo.toml             # Workspace configuration
```

## Prerequisites

- Rust 1.70+ (https://rustup.rs/)
- Flutter 3.0+ (https://flutter.dev/docs/get-started/install)
- Android SDK or iOS SDK (for building mobile app)

## Quick Start

### 1. Start Backend (Terminal 1)

```powershell
cd backend
cargo run --release
```

Backend API runs on `http://localhost:3000`

### 2. Build and Run Mobile App (Terminal 2)

```powershell
cd mobile_app
flutter run
```

Connect a physical device or use an emulator:
- **Android emulator**: Uses `http://10.0.2.2:3000`
- **Physical device**: Uses your PC's LAN IP (e.g., `http://192.168.x.x:3000`)

### 3. Configure API URL in App

Set the backend API URL in the app settings based on your device type

## API Endpoints

### Analysis Endpoints
- `POST /api/analyze/logs` - Analyze system logs
- `POST /api/analyze/network` - Analyze network traffic
- `POST /api/analyze/config` - Audit system configuration

### Recommendation Endpoints
- `GET /api/recommendations` - Get current findings
- `POST /api/recommendations/prioritize` - Prioritize by risk

### Execution Endpoints (Authorization Required)
- `POST /api/execute/patch` - Apply security patches
- `POST /api/execute/harden` - Apply hardening measures
- `POST /api/execute/simulate` - Run lab attack simulation

### Audit Endpoints
- `GET /api/audit-logs` - View all actions
- `GET /api/audit-logs/:id` - View specific action details
- `POST /api/reports/compliance` - Generate compliance report

### Authentication
All endpoints except `/api/health` require:
- Valid JWT token in `Authorization: Bearer <token>` header
- Appropriate role-based permissions
- Explicit user consent for execution endpoints

## Use Cases

### 1. University Lab Environment
Students analyze captured network traffic, identify vulnerabilities, and develop remediation strategies in a controlled lab environment.

### 2. Penetration Testing
Security consultants analyze client systems (with authorization), generate comprehensive reports, and provide remediation guidance.

### 3. Blue Team Operations
Security teams continuously audit configurations, analyze logs, detect anomalies, and respond to incidents with full audit trails.

### 4. Threat Modeling
Researchers simulate attack paths in isolated lab environments to develop better defensive strategies.

## Key Design Principles

1. **Human-in-the-Loop**: All risky actions require explicit user approval
2. **Sandboxed Execution**: Test actions run in isolated environments with rollback capability
3. **Complete Auditability**: Every action logged with timestamp, user, and result
4. **Transparent Reasoning**: All recommendations explain their reasoning
5. **Type Safe**: Compile-time guarantees for authorization checks
6. **Zero-Cost Abstractions**: High performance without compromising safety

## Development

### Building Core Library
```powershell
cd core
cargo build
cargo test
```

### Building Backend Service
```powershell
cd backend
cargo build --release
cargo test
```

### Building Mobile App
```powershell
cd mobile_app
flutter pub get
flutter build apk  # for Android
flutter build ios  # for iOS
```

### Running Tests
```powershell
cargo test --workspace
```

## Configuration

### Backend Configuration (`backend/.env`)
```env
RUST_LOG=info,backend=debug
SANDBOX_ENABLED=false  # Must be explicitly enabled
AUDIT_LOG_PATH=./audit_logs
DATABASE_URL=sqlite:./security_assistant.db
JWT_SECRET=your-secret-key
```

### Execution Policies
- Sandbox is **disabled by default**
- Must be explicitly enabled per session (set `SANDBOX_ENABLED=true`)
- All execution requires user approval and `X-Auth-Token`
- Actions limited to approved scope

### Authorization
Set an auth token for execution requests:

```env
AUTH_TOKEN=change-this-token
```

## Legal & Compliance

- **Terms of Service**: Users must agree to responsible use
- **Authorization**: Only analyze/execute on authorized systems
- **Audit Trail**: Immutable logging for compliance
- **Scope Limitation**: Cannot target systems outside approved scope
- **Regulatory Compliance**: Respects GDPR, CCPA, and local laws

## Security Best Practices

### For Users

1. **Authorization**: Only use on systems you own or have written permission to analyze
2. **Scope**: Define and limit scope before starting analysis
3. **Audit Review**: Regularly review audit logs
4. **Training**: Complete security training before execution privileges
5. **Least Privilege**: Use minimal required role

### For Operators

1. **Network Isolation**: Run in isolated network for lab testing
2. **Access Control**: Restrict backend access to authorized personnel only
3. **Secret Management**: Use strong JWT secrets, rotate regularly
4. **Monitoring**: Monitor for policy violations
5. **Updates**: Keep Rust and dependencies up to date

## Troubleshooting

### Backend won't start
```powershell
# Check Rust installation
rustc --version
cargo --version

# Clear build cache
cargo clean
cargo build
```

### Frontend can't connect to backend
- Verify backend is running on port 3000
- Check CORS configuration
- Verify firewall settings
- Check browser console for errors

### Authorization errors
- Ensure JWT token is valid
- Check user role permissions
- Verify user consent was granted
- Review audit logs for details

## Contributing

Security-critical project. Before contributing:
1. Review ARCHITECTURE.md
2. Ensure all code changes maintain authorization checks
3. Add audit logging for new actions
4. Write tests for security-sensitive code
5. Document security implications

## License & Attribution

This project implements cybersecurity best practices based on:
- NIST Cybersecurity Framework
- OWASP Security Guidelines
- CIS Benchmarks
- Academic research in secure systems

## Support & Reporting

For security concerns:
- Do not create public issues
- Contact security team directly
- Follow coordinated disclosure practices

For bugs and features:
- Create detailed GitHub issues
- Include reproduction steps
- Specify Rust/OS versions

---

**Remember**: With great power comes great responsibility. Use this tool ethically and legally. 🦀🔒
