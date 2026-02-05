//! Network traffic analysis engine

use crate::models::{SecurityFinding, Severity, FindingType, FindingStatus};
use chrono::Utc;
use uuid::Uuid;

pub struct NetworkAnalyzer;

impl NetworkAnalyzer {
    pub fn analyze_network_traffic(pcap_data: &str) -> Vec<SecurityFinding> {
        let mut findings = Vec::new();
        
        // Detect suspicious port access
        let suspicious_ports = vec![4444, 5555, 6666, 8888, 9999];
        for port in suspicious_ports {
            let port_str = format!(":{}", port);
            if pcap_data.contains(&port_str) {
                findings.push(SecurityFinding {
                    id: Uuid::new_v4(),
                    finding_type: FindingType::Anomaly,
                    severity: Severity::Medium,
                    title: format!("Suspicious Port {} Traffic Detected", port),
                    description: format!(
                        "Network traffic on port {} detected - commonly used for backdoors/tunnels",
                        port
                    ),
                    affected_asset: "Network".to_string(),
                    remediation: "Review firewall rules, block unused ports, implement IDS alerts".to_string(),
                    discovered_at: Utc::now(),
                    status: FindingStatus::Open,
                });
                break;
            }
        }
        
        // Detect unencrypted protocols
        let unencrypted_protocols = vec!["TELNET", "FTP", "HTTP", "SMTP"];
        for protocol in unencrypted_protocols {
            if pcap_data.contains(protocol) {
                findings.push(SecurityFinding {
                    id: Uuid::new_v4(),
                    finding_type: FindingType::Configuration,
                    severity: Severity::High,
                    title: format!("Unencrypted {} Traffic Detected", protocol),
                    description: format!(
                        "{} protocol detected - credentials sent in plaintext",
                        protocol
                    ),
                    affected_asset: "Network".to_string(),
                    remediation: format!(
                        "Use encrypted alternatives: SFTP, FTPS, HTTPS, SMTPS, SSH"
                    ),
                    discovered_at: Utc::now(),
                    status: FindingStatus::Open,
                });
            }
        }
        
        // Detect potential data exfiltration
        if let Some(data_volume) = extract_data_volume(pcap_data) {
            if data_volume > 1024 * 1024 * 100 { // 100MB
                findings.push(SecurityFinding {
                    id: Uuid::new_v4(),
                    finding_type: FindingType::Anomaly,
                    severity: Severity::High,
                    title: "Large Data Transfer Detected".to_string(),
                    description: format!(
                        "Unusual volume of outbound data detected: {:.2} MB",
                        data_volume as f64 / (1024.0 * 1024.0)
                    ),
                    affected_asset: "Network".to_string(),
                    remediation: "Investigate destination IPs, review data loss prevention logs".to_string(),
                    discovered_at: Utc::now(),
                    status: FindingStatus::Open,
                });
            }
        }
        
        findings
    }
}

fn extract_data_volume(_pcap_data: &str) -> Option<u64> {
    // In real implementation, parse PCAP binary format
    // For demo, return sample value
    Some(50 * 1024 * 1024) // 50MB
}
