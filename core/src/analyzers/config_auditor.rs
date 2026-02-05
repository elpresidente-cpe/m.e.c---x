//! System configuration auditor

use crate::models::{SecurityFinding, Severity, FindingType, FindingStatus};
use chrono::Utc;
use uuid::Uuid;

pub struct ConfigAuditor;

impl ConfigAuditor {
    pub fn audit_linux_config(config_data: &str) -> Vec<SecurityFinding> {
        let mut findings = Vec::new();
        
        // Check for password policy
        if !config_data.contains("minlen=") || config_data.contains("minlen=5") {
            findings.push(SecurityFinding {
                id: Uuid::new_v4(),
                finding_type: FindingType::Configuration,
                severity: Severity::High,
                title: "Weak Password Policy Configuration".to_string(),
                description: "System password requirements are insufficient - minimum length should be 12+ characters".to_string(),
                affected_asset: "System Configuration".to_string(),
                remediation: "Update /etc/security/pwquality.conf: set minlen=12, dcredit=-1, ucredit=-1".to_string(),
                discovered_at: Utc::now(),
                status: FindingStatus::Open,
            });
        }
        
        // Check for unnecessary services
        let unnecessary_services = vec!["telnet", "rsh", "rlogin", "nis"];
        for service in unnecessary_services {
            if config_data.contains(service) {
                findings.push(SecurityFinding {
                    id: Uuid::new_v4(),
                    finding_type: FindingType::Configuration,
                    severity: Severity::High,
                    title: format!("Unnecessary Service Enabled: {}", service),
                    description: format!(
                        "Legacy insecure service '{}' is enabled",
                        service
                    ),
                    affected_asset: "System Services".to_string(),
                    remediation: format!("Disable service: sudo systemctl disable {}", service),
                    discovered_at: Utc::now(),
                    status: FindingStatus::Open,
                });
            }
        }
        
        // Check SSH configuration
        if config_data.contains("PermitRootLogin yes") {
            findings.push(SecurityFinding {
                id: Uuid::new_v4(),
                finding_type: FindingType::Configuration,
                severity: Severity::Critical,
                title: "SSH Root Login Enabled".to_string(),
                description: "Direct root login via SSH is enabled - critical security risk".to_string(),
                affected_asset: "SSH Configuration".to_string(),
                remediation: "Set 'PermitRootLogin no' in /etc/ssh/sshd_config, restart sshd".to_string(),
                discovered_at: Utc::now(),
                status: FindingStatus::Open,
            });
        }
        
        // Check firewall status
        if config_data.contains("firewall disabled") || config_data.contains("ufw: inactive") {
            findings.push(SecurityFinding {
                id: Uuid::new_v4(),
                finding_type: FindingType::Configuration,
                severity: Severity::High,
                title: "Host Firewall Disabled".to_string(),
                description: "System firewall is not active - no host-based network filtering".to_string(),
                affected_asset: "Firewall".to_string(),
                remediation: "Enable firewall: sudo ufw enable, configure rules for needed services".to_string(),
                discovered_at: Utc::now(),
                status: FindingStatus::Open,
            });
        }
        
        // Check for automatic updates
        if !config_data.contains("auto") && !config_data.contains("unattended-upgrades") {
            findings.push(SecurityFinding {
                id: Uuid::new_v4(),
                finding_type: FindingType::Configuration,
                severity: Severity::Medium,
                title: "Automatic Security Updates Not Configured".to_string(),
                description: "System does not automatically apply security patches".to_string(),
                affected_asset: "System Updates".to_string(),
                remediation: "Install and configure unattended-upgrades for automatic patching".to_string(),
                discovered_at: Utc::now(),
                status: FindingStatus::Open,
            });
        }
        
        findings
    }
    
    pub fn audit_windows_config(config_data: &str) -> Vec<SecurityFinding> {
        let mut findings = Vec::new();
        
        // Check password policy
        if config_data.contains("PasswordHistorySize=0") {
            findings.push(SecurityFinding {
                id: Uuid::new_v4(),
                finding_type: FindingType::Configuration,
                severity: Severity::High,
                title: "No Password History Configured".to_string(),
                description: "Users can reuse old passwords immediately".to_string(),
                affected_asset: "Windows Password Policy".to_string(),
                remediation: "Set PasswordHistorySize to at least 24 via Group Policy".to_string(),
                discovered_at: Utc::now(),
                status: FindingStatus::Open,
            });
        }
        
        // Check for Windows Defender
        if config_data.contains("Windows Defender") && config_data.contains("disabled") {
            findings.push(SecurityFinding {
                id: Uuid::new_v4(),
                finding_type: FindingType::Configuration,
                severity: Severity::High,
                title: "Windows Defender Disabled".to_string(),
                description: "Built-in antimalware protection is disabled".to_string(),
                affected_asset: "Antimalware".to_string(),
                remediation: "Enable Windows Defender or install alternative endpoint protection".to_string(),
                discovered_at: Utc::now(),
                status: FindingStatus::Open,
            });
        }
        
        findings
    }
}
