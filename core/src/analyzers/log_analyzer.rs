//! Log analysis engine for parsing security logs

use crate::models::{SecurityFinding, Severity, FindingType, FindingStatus};
use chrono::Utc;
use uuid::Uuid;
use regex::Regex;

pub struct LogAnalyzer;

impl LogAnalyzer {
    pub fn analyze_apache_logs(logs: &str) -> Vec<SecurityFinding> {
        let mut findings = Vec::new();
        
        // Detect SQL injection attempts
        if let Some(sql_injection_pattern) = create_sql_injection_pattern() {
            let matches: Vec<_> = sql_injection_pattern.find_iter(logs).collect();
            if !matches.is_empty() {
                findings.push(SecurityFinding {
                    id: Uuid::new_v4(),
                    finding_type: FindingType::Vulnerability,
                    severity: Severity::High,
                    title: "Potential SQL Injection Attempts Detected".to_string(),
                    description: format!(
                        "Detected {} potential SQL injection patterns in Apache logs",
                        matches.len()
                    ),
                    affected_asset: "Web Application".to_string(),
                    remediation: "Implement parameterized queries, input validation, and WAF rules".to_string(),
                    discovered_at: Utc::now(),
                    status: FindingStatus::Open,
                });
            }
        }
        
        // Detect excessive 404 errors (possible scanning)
        let error_404_count = logs.matches("404").count();
        if error_404_count > 100 {
            findings.push(SecurityFinding {
                id: Uuid::new_v4(),
                finding_type: FindingType::Anomaly,
                severity: Severity::Medium,
                title: "High Volume of 404 Errors Detected".to_string(),
                description: format!(
                    "{} 404 errors detected - possible vulnerability scanning",
                    error_404_count
                ),
                affected_asset: "Web Server".to_string(),
                remediation: "Review access logs, implement rate limiting, block suspicious IPs".to_string(),
                discovered_at: Utc::now(),
                status: FindingStatus::Open,
            });
        }
        
        // Detect suspicious user agents
        let suspicious_agents = ["sqlmap", "nikto", "nmap", "masscan"];
        for agent in &suspicious_agents {
            if logs.to_lowercase().contains(agent) {
                findings.push(SecurityFinding {
                    id: Uuid::new_v4(),
                    finding_type: FindingType::Anomaly,
                    severity: Severity::High,
                    title: format!("Security Scanning Tool Detected: {}", agent),
                    description: format!(
                        "User agent containing '{}' detected - possible automated security scanning",
                        agent
                    ),
                    affected_asset: "Web Server".to_string(),
                    remediation: "Investigate source IP, review scan scope, implement blocking rules".to_string(),
                    discovered_at: Utc::now(),
                    status: FindingStatus::Open,
                });
            }
        }
        
        findings
    }
    
    pub fn analyze_system_logs(logs: &str) -> Vec<SecurityFinding> {
        let mut findings = Vec::new();
        
        // Detect failed login attempts
        let failed_login_count = logs.matches("Failed password").count() 
            + logs.matches("authentication failure").count()
            + logs.matches("Invalid user").count();
        
        if failed_login_count > 10 {
            findings.push(SecurityFinding {
                id: Uuid::new_v4(),
                finding_type: FindingType::Anomaly,
                severity: Severity::Medium,
                title: "High Volume of Failed Login Attempts".to_string(),
                description: format!(
                    "Detected {} failed authentication attempts - possible brute force attack",
                    failed_login_count
                ),
                affected_asset: "System Authentication".to_string(),
                remediation: "Enable account lockout, implement fail2ban, use SSH keys, enable MFA".to_string(),
                discovered_at: Utc::now(),
                status: FindingStatus::Open,
            });
        }
        
        // Detect privilege escalation attempts
        if logs.contains("sudo") || logs.contains("SUDO") {
            findings.push(SecurityFinding {
                id: Uuid::new_v4(),
                finding_type: FindingType::Anomaly,
                severity: Severity::Medium,
                title: "Sudo Usage Detected".to_string(),
                description: "Review sudo logs for unauthorized privilege escalation attempts".to_string(),
                affected_asset: "System Privileges".to_string(),
                remediation: "Audit sudo usage, implement logging, use sudo session recording".to_string(),
                discovered_at: Utc::now(),
                status: FindingStatus::Open,
            });
        }
        
        findings
    }
}

fn create_sql_injection_pattern() -> Option<Regex> {
    Regex::new(
        r"(?i)(union\s+select|select\s+.*\s+from|insert\s+into|delete\s+from|drop\s+table|;\s*drop|exec\(|execute\()"
    ).ok()
}
