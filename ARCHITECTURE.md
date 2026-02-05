# Rust Cybersecurity Assistant - System Architecture

## Overview

A defensive-first, human-authorized cybersecurity analysis platform built in Rust. Emphasizes safety, auditability, and human control over autonomous operation.

## Core Principles

1. **Human Authorization Required** - No actions without explicit user consent
2. **Analysis ≠ Execution** - Clear separation of concerns
3. **Sandboxed Execution** - All test operations isolated and logged
4. **Audit Trail** - Complete logging of all recommendations and actions
5. **Defensive First** - Primary use for blue-team security
6. **Transparent Design** - Clear code flow, no hidden operations

## System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Frontend Dashboard                        │
│                    (React/TypeScript)                        │
└────────────────────────────────────────────────────────────┘
                             ↓
┌─────────────────────────────────────────────────────────────┐
│                    API Gateway (Axum)                        │
│        Authentication | Authorization | Rate Limiting        │
└────────────────────────────────────────────────────────────┘
                             ↓
┌──────────────────────────────────────────────────────────────┐
│                   Core Analysis Engine                        │
├──────────────────────────────────────────────────────────────┤
│                                                               │
│  1. DATA INGESTION LAYER                                     │
│     ├─ Log Parser (syslog, Windows, application logs)       │
│     ├─ Network Traffic Analyzer (PCAP, flow data)           │
│     ├─ Configuration Auditor (system configs, policies)     │
│     └─ Vulnerability Scanner (local scan integration)       │
│                                                               │
│  2. ANALYSIS LAYER (Rule-Based + Optional ML)               │
│     ├─ Vulnerability Assessment Module                      │
│     ├─ Threat Pattern Recognition                           │
│     ├─ Configuration Compliance Checker                     │
│     ├─ Anomaly Detection Engine                             │
│     └─ Risk Scoring System                                  │
│                                                               │
│  3. RECOMMENDATION ENGINE                                    │
│     ├─ Vulnerability Ranking (CVSS, business impact)        │
│     ├─ Remediation Suggestions                              │
│     ├─ Attack Path Simulation (lab-only)                    │
│     ├─ Hardening Recommendations                            │
│     └─ Compliance Gap Analysis                              │
│                                                               │
│  4. EXECUTION SANDBOX (Disabled by Default)                 │
│     ├─ Patch Application Framework                          │
│     ├─ Configuration Hardening Runner                       │
│     ├─ Controlled Lab Test Executor                         │
│     └─ Rollback Mechanism                                   │
│                                                               │
│  5. AUDIT & LOGGING SUBSYSTEM                               │
│     ├─ Action Audit Log (JSON, searchable)                  │
│     ├─ User Activity Tracking                               │
│     ├─ Authorization Decision Log                           │
│     └─ Compliance Report Generator                          │
│                                                               │
└──────────────────────────────────────────────────────────────┘
```

## Module Breakdown

### 1. Core Library (`core/`)

**Responsibility**: Reusable analysis and data structures

```rust
core/
├── src/
│   ├── lib.rs
│   ├── models/
│   │   ├── vulnerability.rs     // CVE, CVSS, impact data
│   │   ├── finding.rs           // Security findings
│   │   ├── asset.rs             // System/network assets
│   │   ├── policy.rs            // Security policies
│   │   └── audit_event.rs       // Audit log events
│   ├── analyzers/
│   │   ├── mod.rs
│   │   ├── log_analyzer.rs      // Parse & analyze logs
│   │   ├── network_analyzer.rs  // Network traffic analysis
│   │   ├── config_auditor.rs    // Configuration review
│   │   └── vuln_scanner.rs      // Vulnerability detection
│   ├── recommendation_engine/
│   │   ├── mod.rs
│   │   ├── risk_scoring.rs      // CVSS, custom scoring
│   │   ├── remediation.rs       // Fix suggestions
│   │   └── attack_simulator.rs  // Lab-only path simulation
│   ├── sandbox/
│   │   ├── mod.rs
│   │   ├── executor.rs          // Safe execution framework
│   │   ├── rollback.rs          // Undo mechanisms
│   │   └── policy.rs            // Execution constraints
│   └── audit/
│       ├── mod.rs
│       ├── logger.rs            // Event logging
│       ├── reporter.rs          // Report generation
│       └── compliance.rs        // Compliance tracking
```

### 2. Backend Service (`backend/`)

**Responsibility**: REST API, orchestration, persistence

```rust
backend/
├── src/
│   ├── main.rs
│   ├── api/
│   │   ├── mod.rs
│   │   ├── analysis.rs          // POST /api/analyze
│   │   ├── recommendations.rs   // GET /api/recommendations
│   │   ├── execute.rs           // POST /api/execute (auth required)
│   │   ├── audit.rs             // GET /api/audit-logs
│   │   └── reports.rs           // GET /api/reports
│   ├── auth/
│   │   ├── mod.rs
│   │   ├── user.rs
│   │   ├── rbac.rs              // Role-Based Access Control
│   │   └── consent.rs           // Explicit action approval
│   ├── db/
│   │   ├── mod.rs
│   │   ├── models.rs            // Database schemas
│   │   └── migrations.rs        // Database setup
│   ├── handlers/
│   │   ├── mod.rs
│   │   ├── analysis_handler.rs
│   │   ├── execution_handler.rs
│   │   └── error_handler.rs
│   └── middleware/
│       ├── mod.rs
│       ├── auth_middleware.rs
│       ├── logging_middleware.rs
│       └── rate_limit_middleware.rs
```

### 3. Frontend (`frontend/`)

**Responsibility**: User interface, authorization UI, dashboard

- Analysis dashboard
- Real-time findings display
- Risk prioritization board
- Remediation tracking
- Audit log viewer
- Execution approval workflow
- Report generation UI

## Data Flow & Safety Patterns

### Analysis Flow (Safe - No Side Effects)

```
User Input → Parse → Analyze → Recommend → Response
  (No external changes)
```

### Execution Flow (Protected - Multiple Checkpoints)

```
User Request
    ↓
Authorization Check (User role, scope)
    ↓
Explicit Consent Form (Show what will execute)
    ↓
Sandbox Capability Check (Is execution enabled?)
    ↓
Pre-flight Validation (Will this work? Can we rollback?)
    ↓
Execute in Isolated Environment
    ↓
Log All Actions
    ↓
Verify Results
    ↓
Offer Rollback if Needed
```

## Rule-Based vs AI/ML Decision

### Rule-Based (Immediate Implementation)

- Configuration compliance checking
- Known vulnerability detection (CVE databases)
- Network anomaly detection (baselines + thresholds)
- Log pattern matching
- Policy violation detection
- CVSS-based risk scoring

**Advantages**: Explainable, auditable, no training data required, deterministic

### ML/Optional Components (Phase 2)

- Behavioral anomaly detection (requires training on normal behavior)
- Log clustering for event correlation
- Attack chain prediction (optional, transparent)
- False positive filtering
- Adaptive baselines

**Constraints**: Must be explainable, offline-trainable, results logged and reviewable

## Rust Safety Advantages for Security Tooling

1. **Memory Safety** - No buffer overflows in parsing hostile data
2. **Type Safety** - Authorization levels are compile-time checked
3. **Fearless Concurrency** - Safe async analysis of multiple logs/flows
4. **Zero-Cost Abstractions** - High performance without GC pauses
5. **Ownership Model** - Clear resource tracking for sensitive data
6. **Pattern Matching** - Safe, exhaustive log parsing

## Safe Design Patterns

### 1. Authorization Decorator Pattern

```rust
#[require_auth("admin", "execute_actions")]
async fn execute_remediation(
    auth: AuthContext,
    action: RemediationAction,
) -> Result<ExecutionResult> {
    // Only executes if auth passes
}
```

### 2. Sealed Execution Box

```rust
let execution = ExecutionBox::new(action)
    .with_sandbox(SandboxPolicy::Strict)
    .with_timeout(Duration::from_secs(300))
    .with_rollback(RollbackStrategy::Automatic)
    .execute_if_approved(user_consent)?;
```

### 3. Audit Trail Wrapper

```rust
let audit_result = audit_logger.log_action(
    user_id,
    ActionType::Execute,
    action,
    action_result,
    timestamp,
).await?;
```

## Acceptable Use Cases

### 1. University Lab Environment

- Students analyze captured network traffic
- Safe log analysis on test systems
- Vulnerability discovery in sandboxed VMs
- Remediation strategy planning

### 2. Professional Penetration Testing

- Pre-engagement analysis of client systems (with authorization)
- Vulnerability assessment (no exploitation)
- Proof-of-concept execution in isolated lab
- Comprehensive reporting

### 3. Blue Team Security Operations

- Continuous configuration auditing of production systems
- Security log analysis and alerting
- Incident response investigation
- Compliance reporting

### 4. Threat Modeling & Research

- Attack path simulation in controlled lab
- Defense strategy analysis
- Threat intelligence integration
- Policy recommendation generation

## Ethical & Legal Safeguards

1. **Terms of Service Agreement** - User accepts responsible use before first login
2. **Scope Authorization** - Can only analyze/execute on pre-approved systems
3. **Action Approval Workflow** - Execution requires explicit consent per action
4. **Immutable Audit Trail** - All actions logged with timestamps and user ID
5. **Compliance Checking** - Validates actions against jurisdictional laws
6. **Training Requirement** - Users complete security training before execution privileges

## Example Implementation: CVE Analysis Pipeline

```
1. USER INPUT
   ├─ System logs from Apache/Nginx
   ├─ Package inventory
   └─ Network configuration

2. ANALYSIS (Rule-Based)
   ├─ Log parser extracts error patterns
   ├─ Matches against known exploit signatures
   ├─ Checks packages against CVE database
   └─ Correlates findings

3. RECOMMENDATION
   ├─ Assigns CVSS scores
   ├─ Suggests patches (from official repos)
   ├─ Recommends WAF rules
   └─ Provides remediation order

4. OPTIONAL EXECUTION (Lab Only)
   ├─ User approves patch application
   ├─ System sandboxes and patches test VM
   ├─ Verifies vulnerability closed
   └─ Logs rollback option

5. REPORTING
   ├─ Generates executive summary
   ├─ Details all findings
   ├─ Documents actions taken
   └─ Provides compliance mapping
```

## Security Principles

- **Defense in Depth**: Multiple validation layers
- **Least Privilege**: Users have minimal required access
- **Separation of Duties**: Analysis separate from execution
- **Auditability**: Every action traceable
- **Fail-Safe**: Default to safe/deny mode
- **Transparency**: Clear what the system can/will do

## Compliance & Responsible AI

- Follows NIST Cybersecurity Framework
- Respects regional data protection laws (GDPR, CCPA, etc.)
- Transparent about limitations and decision rationale
- No autonomous attacks or unauthorized scanning
- Clear attribution of analysis recommendations
- Periodic audit trail review and compliance reporting
