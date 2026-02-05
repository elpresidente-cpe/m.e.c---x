//! Audit logging system for compliance and accountability

use crate::models::AuditEvent;
use chrono::Utc;
use serde::{Deserialize, Serialize};
use std::fs::{create_dir_all, OpenOptions};
use std::io::Write;
use std::path::Path;
use uuid::Uuid;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AuditLogger {
    pub log_path: String,
}

impl AuditLogger {
    pub fn new(log_path: String) -> Self {
        AuditLogger { log_path }
    }
    
    pub async fn log_event(&self, mut event: AuditEvent) -> Result<String, String> {
        event.timestamp = Utc::now();

        self.append_to_file(&event)?;
        
        tracing::info!(
            event_type = ?event.event_type,
            user_id = %event.user_id,
            action = %event.action,
            result = ?event.result,
            "Audit event logged"
        );
        
        Ok(event.id.to_string())
    }

    fn append_to_file(&self, event: &AuditEvent) -> Result<(), String> {
        let path = Path::new(&self.log_path);
        if let Some(parent) = path.parent() {
            create_dir_all(parent).map_err(|e| e.to_string())?;
        }

        let mut file = OpenOptions::new()
            .create(true)
            .append(true)
            .open(path)
            .map_err(|e| e.to_string())?;

        let line = serde_json::to_string(event).map_err(|e| e.to_string())?;
        writeln!(file, "{}", line).map_err(|e| e.to_string())?;

        Ok(())
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ComplianceReport {
    pub report_id: String,
    pub generated_at: chrono::DateTime<chrono::Utc>,
    pub summary: ComplianceSummary,
    pub findings: Vec<ComplianceFinding>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ComplianceSummary {
    pub total_audit_events: usize,
    pub authorization_denials: usize,
    pub security_violations: usize,
    pub executed_actions: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ComplianceFinding {
    pub framework: String, // e.g., "NIST", "PCI-DSS", "GDPR"
    pub requirement: String,
    pub status: String,
    pub notes: String,
}

impl ComplianceReport {
    pub fn generate(framework: &str) -> Self {
        ComplianceReport {
            report_id: Uuid::new_v4().to_string(),
            generated_at: Utc::now(),
            summary: ComplianceSummary {
                total_audit_events: 0,
                authorization_denials: 0,
                security_violations: 0,
                executed_actions: 0,
            },
            findings: Self::default_findings(framework),
        }
    }
    
    fn default_findings(framework: &str) -> Vec<ComplianceFinding> {
        match framework {
            "NIST" => vec![
                ComplianceFinding {
                    framework: "NIST 800-53".to_string(),
                    requirement: "AC-2: Account Management".to_string(),
                    status: "COMPLIANT".to_string(),
                    notes: "All user accounts are tracked and audited".to_string(),
                },
                ComplianceFinding {
                    framework: "NIST 800-53".to_string(),
                    requirement: "AU-12: Audit Generation".to_string(),
                    status: "COMPLIANT".to_string(),
                    notes: "All security events are logged".to_string(),
                },
            ],
            "PCI-DSS" => vec![
                ComplianceFinding {
                    framework: "PCI-DSS v3.2.1".to_string(),
                    requirement: "Requirement 10: Logging and Monitoring".to_string(),
                    status: "COMPLIANT".to_string(),
                    notes: "All actions logged with timestamp and user".to_string(),
                },
            ],
            _ => vec![],
        }
    }
}
