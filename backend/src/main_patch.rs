// Add these endpoint handlers after the existing code in main.rs:

// Public scan endpoint (no auth required for testing)
async fn scan_system_public(
    State(state): State<AppState>,
) -> Json<serde_json::Value> {
    let snapshot = SystemMonitor::scan_system();
    let threats = SystemMonitor::detect_threats(&snapshot);

    // Store the scan results
    if let Ok(mut last_scan) = state.last_scan.lock() {
        *last_scan = Some(snapshot.clone());
    }

    if let Ok(mut threat_list) = state.threats.lock() {
        threat_list.extend(threats);
    }

    Json(serde_json::json!({
        "status": "success",
        "processes": snapshot.processes.len(),
        "network_connections": snapshot.network_connections.len(),
        "threats_detected": snapshot.threat_level,
        "timestamp": chrono::Utc::now()
    }))
}

// Public threats endpoint (no auth required for testing)
async fn get_threats_public(
    State(state): State<AppState>,
) -> Json<serde_json::Value> {
    let threats = state
        .threats
        .lock()
        .map(|t| t.clone())
        .unwrap_or_default();

    Json(serde_json::json!({
        "threats": threats,
        "count": threats.len(),
        "timestamp": chrono::Utc::now()
    }))
}
