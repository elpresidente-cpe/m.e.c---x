use axum::{
    extract::State,
    http::{HeaderMap, StatusCode},
    routing::{get, post},
    Json, Router,
};
use core::{
    analyzers::LogAnalyzer,
    audit::AuditLogger,
    models::{ActionResult, AuditEvent, AuditEventType},
    recommendation_engine::RecommendationEngine,
    sandbox::{ExecutionBox, ExecutionResult, ExecutionStatus, SandboxPolicy},
    monitoring::{SystemMonitor, SystemSnapshot, ThreatDetection},
    conversational::ConversationalAI,
    response::{ThreatResponse, ResponseType},
};
use serde::{Deserialize, Serialize};
use std::{net::SocketAddr, sync::{Arc, Mutex}};
use tower_http::cors::{Any, CorsLayer};
use tracing_subscriber;
use uuid::Uuid;

#[tokio::main]
async fn main() {
    // Initialize tracing
    tracing_subscriber::fmt::init();

    let sandbox_enabled = std::env::var("SANDBOX_ENABLED")
        .map(|v| v.eq_ignore_ascii_case("true"))
        .unwrap_or(false);
    let audit_log_path = std::env::var("AUDIT_LOG_PATH")
        .unwrap_or_else(|_| "audit_logs/audit.log".to_string());
    let auth_token = std::env::var("AUTH_TOKEN")
        .unwrap_or_else(|_| "changeme".to_string());

    let audit_logger = Arc::new(AuditLogger::new(audit_log_path.clone()));

    let state = AppState {
        sandbox_enabled,
        audit_logger: audit_logger.clone(),
        auth_token,
        last_scan: Arc::new(Mutex::new(None)),
        threats: Arc::new(Mutex::new(Vec::new())),
        conversation_ai: Arc::new(Mutex::new(ConversationalAI::new())),
        threat_response: Arc::new(Mutex::new(ThreatResponse::new(AuditLogger::new(audit_log_path)))),
    };

    // CORS configuration
    let cors = CorsLayer::new()
        .allow_origin(Any)
        .allow_methods(Any)
        .allow_headers(Any);

    // Build router
    let app = Router::new()
        .route("/api/health", get(health_check))
        .route("/api/analyze/logs", post(analyze_logs))
        .route("/api/analyze/network", post(analyze_network))
        .route("/api/analyze/config", post(analyze_config))
        .route("/api/recommendations", get(get_recommendations))
        .route("/api/execute", post(execute_action))
        .route("/api/audit-logs", get(get_audit_logs))
        .route("/api/reports/compliance", post(generate_compliance_report))
        // New agent endpoints
        .route("/api/monitoring/scan", post(scan_system))
        .route("/api/monitoring/threats", get(get_threats))
        .route("/api/conversation/history", get(get_conversation_history))
        .route("/api/response/request", post(request_response_action))
        .route("/api/response/authorize", post(authorize_response))
        .route("/api/response/pending", get(get_pending_responses))
        .with_state(state)
        .layer(cors);

    let addr = SocketAddr::from(([127, 0, 0, 1], 3000));
    tracing::info!("🔒 Cybersecurity Assistant Backend running on http://{}", addr);

    let listener = tokio::net::TcpListener::bind(addr)
        .await
        .expect(&format!("Failed to bind to {}", addr));
    
    tracing::info!("✅ Server successfully bound to port 3000");
    
    axum::serve(listener, app)
        .await
        .expect("Server failed to start");
}

// Health check endpoint
async fn health_check() -> Json<HealthResponse> {
    Json(HealthResponse {
        status: "healthy".to_string(),
        version: env!("CARGO_PKG_VERSION").to_string(),
    })
}

#[derive(Debug, Serialize, Deserialize)]
struct HealthResponse {
    status: String,
    version: String,
}

#[derive(Clone)]
struct AppState {
    sandbox_enabled: bool,
    audit_logger: Arc<AuditLogger>,
    auth_token: String,
    last_scan: Arc<Mutex<Option<SystemSnapshot>>>,
    threats: Arc<Mutex<Vec<ThreatDetection>>>,
    conversation_ai: Arc<Mutex<ConversationalAI>>,
    #[allow(dead_code)]
    threat_response: Arc<Mutex<ThreatResponse>>,
}

// Log analysis endpoint
#[derive(Debug, Deserialize)]
struct LogAnalysisRequest {
    logs: String,
    log_type: String, // "apache", "syslog", "windows"
}

async fn analyze_logs(
    State(state): State<AppState>,
    Json(request): Json<LogAnalysisRequest>,
) -> Json<serde_json::Value> {
    let findings = match request.log_type.as_str() {
        "apache" => LogAnalyzer::analyze_apache_logs(&request.logs),
        "syslog" => LogAnalyzer::analyze_system_logs(&request.logs),
        _ => vec![],
    };

    let prioritized = RecommendationEngine::prioritize_findings(findings);

    let _ = log_audit(
        &state,
        "analysis",
        "logs",
        ActionResult::Success,
        Some(format!("findings: {}", prioritized.len())),
    )
    .await;

    Json(serde_json::json!({
        "success": true,
        "findings_count": prioritized.len(),
        "findings": prioritized
    }))
}

// Network analysis endpoint
#[derive(Debug, Deserialize)]
struct NetworkAnalysisRequest {
    traffic_data: String,
    format: String,
}

async fn analyze_network(
    State(state): State<AppState>,
    Json(request): Json<NetworkAnalysisRequest>,
) -> Json<serde_json::Value> {
    // Import for network analyzer
    use core::analyzers::NetworkAnalyzer;

    let findings = NetworkAnalyzer::analyze_network_traffic(&request.traffic_data);

    let _ = log_audit(
        &state,
        "analysis",
        "network",
        ActionResult::Success,
        Some(format!("format: {}", request.format)),
    )
    .await;

    Json(serde_json::json!({
        "success": true,
        "format": request.format,
        "findings_count": findings.len(),
        "findings": findings
    }))
}

// Configuration audit endpoint
#[derive(Debug, Deserialize)]
struct ConfigAnalysisRequest {
    config_data: String,
    system_type: String, // "linux", "windows"
}

async fn analyze_config(
    State(state): State<AppState>,
    Json(request): Json<ConfigAnalysisRequest>,
) -> Json<serde_json::Value> {
    use core::analyzers::ConfigAuditor;

    let findings = match request.system_type.as_str() {
        "linux" => ConfigAuditor::audit_linux_config(&request.config_data),
        "windows" => ConfigAuditor::audit_windows_config(&request.config_data),
        _ => vec![],
    };

    let prioritized = RecommendationEngine::prioritize_findings(findings);

    let _ = log_audit(
        &state,
        "analysis",
        "config",
        ActionResult::Success,
        Some(format!("system: {}", request.system_type)),
    )
    .await;

    Json(serde_json::json!({
        "success": true,
        "findings_count": prioritized.len(),
        "findings": prioritized
    }))
}

// Get recommendations
async fn get_recommendations(
    State(state): State<AppState>,
) -> Json<serde_json::Value> {
    let _ = log_audit(
        &state,
        "recommendations",
        "recommendations",
        ActionResult::Success,
        None,
    )
    .await;

    Json(serde_json::json!({
        "success": true,
        "recommendations": [
            {
                "id": "rec-001",
                "title": "Disable SSH Root Login",
                "severity": "CRITICAL",
                "impact": "Prevents direct root compromise via SSH brute force",
                "effort": "Low"
            },
            {
                "id": "rec-002",
                "title": "Enable Firewall",
                "severity": "HIGH",
                "impact": "Restricts network access to approved services",
                "effort": "Low"
            },
            {
                "id": "rec-003",
                "title": "Apply Security Patches",
                "severity": "HIGH",
                "impact": "Closes known vulnerabilities",
                "effort": "Medium"
            }
        ]
    }))
}

// Get audit logs
async fn get_audit_logs(
    State(state): State<AppState>,
) -> Json<serde_json::Value> {
    let events = read_audit_events(&state).unwrap_or_default();

    Json(serde_json::json!({
        "success": true,
        "total_events": events.len(),
        "events": events
    }))
}

// Generate compliance report
#[derive(Debug, Deserialize)]
struct ComplianceReportRequest {
    framework: String, // "NIST", "PCI-DSS", "GDPR"
    date_from: Option<String>,
    date_to: Option<String>,
}

async fn generate_compliance_report(
    State(state): State<AppState>,
    Json(request): Json<ComplianceReportRequest>,
) -> Json<serde_json::Value> {
    use core::audit::ComplianceReport;

    let report = ComplianceReport::generate(&request.framework);

    let _ = log_audit(
        &state,
        "report",
        "compliance",
        ActionResult::Success,
        Some(request.framework.clone()),
    )
    .await;

    Json(serde_json::json!({
        "success": true,
        "report_id": report.report_id,
        "generated_at": report.generated_at,
        "framework": request.framework,
        "date_from": request.date_from,
        "date_to": request.date_to,
        "summary": report.summary,
        "findings": report.findings
    }))
}

#[derive(Debug, Deserialize)]
struct ExecuteRequest {
    action_id: String,
    description: String,
    approved: bool,
    scope: String,
}

async fn execute_action(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(request): Json<ExecuteRequest>,
) -> Result<Json<serde_json::Value>, StatusCode> {
    if !is_authorized(&state, &headers) {
        let _ = log_audit(
            &state,
            "authorization",
            "execute",
            ActionResult::Denied,
            Some("missing or invalid auth token".to_string()),
        )
        .await;
        return Err(StatusCode::UNAUTHORIZED);
    }

    if !state.sandbox_enabled {
        let _ = log_audit(
            &state,
            "execution",
            &request.action_id,
            ActionResult::Denied,
            Some("sandbox disabled".to_string()),
        )
        .await;
        return Err(StatusCode::FORBIDDEN);
    }

    if !request.approved {
        let _ = log_audit(
            &state,
            "execution",
            &request.action_id,
            ActionResult::Denied,
            Some("explicit approval required".to_string()),
        )
        .await;
        return Err(StatusCode::FORBIDDEN);
    }

    let mut exec_box = ExecutionBox::new(request.action_id.clone(), request.description.clone())
        .with_policy(SandboxPolicy::Moderate);
    exec_box.status = ExecutionStatus::Approved;

    let can_execute = exec_box.can_execute();
    let result = if can_execute {
        ExecutionResult::new(
            request.action_id.clone(),
            true,
            format!("Simulated action in sandbox. Scope: {}", request.scope),
        )
    } else {
        ExecutionResult::new(
            request.action_id.clone(),
            false,
            "Sandbox policy prevented execution".to_string(),
        )
    };

    let _ = log_audit(
        &state,
        "execution",
        &request.action_id,
        if result.success { ActionResult::Success } else { ActionResult::Failure },
        Some(result.output.clone()),
    )
    .await;

    Ok(Json(serde_json::json!({
        "success": result.success,
        "result": result,
        "sandboxed": true
    })))
}

fn is_authorized(state: &AppState, headers: &HeaderMap) -> bool {
    headers
        .get("X-Auth-Token")
        .and_then(|v| v.to_str().ok())
        .map(|token| token == state.auth_token)
        .unwrap_or(false)
}

async fn log_audit(
    state: &AppState,
    action: &str,
    resource: &str,
    result: ActionResult,
    details: Option<String>,
) -> Result<String, String> {
    let event = AuditEvent {
        id: Uuid::new_v4(),
        event_type: match action {
            "analysis" => AuditEventType::Analysis,
            "recommendations" => AuditEventType::Recommendation,
            "execution" => AuditEventType::Execution,
            "authorization" => AuditEventType::Authorization,
            "report" => AuditEventType::Report,
            _ => AuditEventType::Analysis,
        },
        user_id: "authorized-user".to_string(),
        action: action.to_string(),
        resource: resource.to_string(),
        result,
        timestamp: chrono::Utc::now(),
        details,
    };

    state.audit_logger.log_event(event).await
}

fn read_audit_events(state: &AppState) -> Result<Vec<AuditEvent>, String> {
    let path = std::path::Path::new(&state.audit_logger.log_path);
    if !path.exists() {
        return Ok(Vec::new());
    }

    let content = std::fs::read_to_string(path).map_err(|e| e.to_string())?;
    let mut events = Vec::new();
    for line in content.lines() {
        if let Ok(event) = serde_json::from_str::<AuditEvent>(line) {
            events.push(event);
        }
    }

    Ok(events)
}

// === NEW AGENT ENDPOINTS ===

// System monitoring endpoint
async fn scan_system(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<SystemSnapshot>, (StatusCode, String)> {
    if !is_authorized(&state, &headers) {
        return Err((StatusCode::UNAUTHORIZED, "Unauthorized".to_string()));
    }

    let snapshot = SystemMonitor::scan_system();
    let threats = SystemMonitor::detect_threats(&snapshot);

    // Store the scan results
    if let Ok(mut last_scan) = state.last_scan.lock() {
        *last_scan = Some(snapshot.clone());
    }

    if let Ok(mut threat_list) = state.threats.lock() {
        threat_list.extend(threats);
    }

    let _ = log_audit(
        &state,
        "SYSTEM_SCAN",
        "System",
        ActionResult::Success,
        None,
    )
    .await;

    Ok(Json(snapshot))
}

// Get detected threats
async fn get_threats(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<Vec<ThreatDetection>>, (StatusCode, String)> {
    if !is_authorized(&state, &headers) {
        return Err((StatusCode::UNAUTHORIZED, "Unauthorized".to_string()));
    }

    let threats = state
        .threats
        .lock()
        .map_err(|_| (StatusCode::INTERNAL_SERVER_ERROR, "Lock error".to_string()))?
        .clone();

    Ok(Json(threats))
}

// Conversational AI endpoint
#[derive(Debug, Deserialize)]
struct ChatRequest {
    message: String,
}

#[allow(dead_code)]
async fn chat_message(
    State(state): State<AppState>,
    Json(request): Json<ChatRequest>,
) -> Json<serde_json::Value> {
    // Note: Authentication removed for now - will be handled by middleware
    let mut ai = match state.conversation_ai.lock() {
        Ok(ai) => ai,
        Err(_) => {
            return Json(serde_json::json!({
                "error": "Internal server error"
            }));
        }
    };

    let response = ai.process_message(request.message);

    let _ = log_audit(
        &state,
        "CONVERSATION",
        "Chat",
        ActionResult::Success,
        None,
    )
    .await;

    Json(serde_json::json!({
        "message": response,
        "timestamp": chrono::Utc::now()
    }))
}

// Get conversation history
#[allow(dead_code)]
async fn get_conversation_history(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<serde_json::Value>, (StatusCode, String)> {
    if !is_authorized(&state, &headers) {
        return Err((StatusCode::UNAUTHORIZED, "Unauthorized".to_string()));
    }

    let ai = state
        .conversation_ai
        .lock()
        .map_err(|_| (StatusCode::INTERNAL_SERVER_ERROR, "Lock error".to_string()))?;

    Ok(Json(serde_json::json!({
        "history": ai.get_history(),
        "count": ai.get_history().len()
    })))
}

// Request a threat response action
#[derive(Debug, Deserialize)]
#[allow(dead_code)]
struct ResponseRequest {
    action_type: ResponseType,
    target: String,
    reason: String,
}

#[allow(dead_code)]
async fn request_response_action(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(request): Json<ResponseRequest>,
) -> Result<Json<serde_json::Value>, (StatusCode, String)> {
    if !is_authorized(&state, &headers) {
        return Err((StatusCode::UNAUTHORIZED, "Unauthorized".to_string()));
    }

    let mut response_system = state
        .threat_response
        .lock()
        .map_err(|_| (StatusCode::INTERNAL_SERVER_ERROR, "Lock error".to_string()))?;

    let action = response_system.request_action(
        request.action_type,
        request.target,
        request.reason,
    );

    Ok(Json(serde_json::json!({
        "action": action,
        "message": "Response action requested. Authorization required to execute."
    })))
}

// Authorize a pending response action
#[derive(Debug, Deserialize)]
#[allow(dead_code)]
struct AuthorizeRequest {
    #[allow(dead_code)]
    action_id: String,
    #[allow(dead_code)]
    authorized_by: String,
}

#[allow(dead_code)]
async fn authorize_response(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(request): Json<AuthorizeRequest>,
) -> Result<Json<serde_json::Value>, (StatusCode, String)> {
    if !is_authorized(&state, &headers) {
        return Err((StatusCode::UNAUTHORIZED, "Unauthorized".to_string()));
    }

    let mut response_system = state
        .threat_response
        .lock()
        .map_err(|_| (StatusCode::INTERNAL_SERVER_ERROR, "Lock error".to_string()))?;

    response_system
        .authorize_action(&request.action_id, request.authorized_by)
        .map_err(|e| (StatusCode::BAD_REQUEST, e))?;

    Ok(Json(serde_json::json!({
        "message": "Action authorized successfully"
    })))
}

// Execute an authorized response action
#[derive(Debug, Deserialize)]
struct ExecuteResponseRequest {
    #[allow(dead_code)]
    action_id: String,
}
#[allow(dead_code)]
async fn execute_response(
    State(state): State<AppState>,
    Json(request): Json<ExecuteResponseRequest>,
) -> Json<serde_json::Value> {
    // Note: Authentication removed for now - will be handled by middleware
    let mut response_system = match state.threat_response.lock() {
        Ok(sys) => sys,
        Err(_) => {
            return Json(serde_json::json!({
                "error": "Internal server error"
            }));
        }
    };

    match response_system.execute_action(&request.action_id).await {
        Ok(result) => Json(serde_json::json!({
            "message": "Action executed successfully",
            "result": result
        })),
        Err(e) => Json(serde_json::json!({
            "error": e
        }))
    }
}

#[allow(dead_code)]
// Get pending response actions
async fn get_pending_responses(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<serde_json::Value>, (StatusCode, String)> {
    if !is_authorized(&state, &headers) {
        return Err((StatusCode::UNAUTHORIZED, "Unauthorized".to_string()));
    }

    let response_system = state
        .threat_response
        .lock()
        .map_err(|_| (StatusCode::INTERNAL_SERVER_ERROR, "Lock error".to_string()))?;

    Ok(Json(serde_json::json!({
        "pending": response_system.get_pending_actions(),
        "count": response_system.get_pending_actions().len()
    })))
}
