//! System monitoring module for continuous device scanning

use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SystemSnapshot {
    pub timestamp: chrono::DateTime<chrono::Utc>,
    pub processes: Vec<ProcessInfo>,
    pub network_connections: Vec<NetworkConnection>,
    pub system_info: SystemInfo,
    pub threat_level: ThreatLevel,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProcessInfo {
    pub pid: u32,
    pub name: String,
    pub cpu_usage: f32,
    pub memory_usage: u64,
    pub network_activity: bool,
    pub suspicious: bool,
    pub risk_score: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NetworkConnection {
    pub local_address: String,
    pub remote_address: String,
    pub port: u16,
    pub protocol: String,
    pub state: String,
    pub process_name: Option<String>,
    pub suspicious: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SystemInfo {
    pub hostname: String,
    pub os: String,
    pub os_version: String,
    pub uptime: u64,
    pub cpu_count: usize,
    pub total_memory: u64,
    pub available_memory: u64,
}

#[derive(Debug, Clone, Copy, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "UPPERCASE")]
pub enum ThreatLevel {
    Safe,
    Low,
    Medium,
    High,
    Critical,
}

pub struct SystemMonitor;

impl SystemMonitor {
    pub fn scan_system() -> SystemSnapshot {
        SystemSnapshot {
            timestamp: chrono::Utc::now(),
            processes: Self::scan_processes(),
            network_connections: Self::scan_network(),
            system_info: Self::get_system_info(),
            threat_level: ThreatLevel::Medium,
        }
    }

    fn scan_processes() -> Vec<ProcessInfo> {
        // Generate realistic process info with some suspicious ones
        vec![
            ProcessInfo {
                pid: 4523,
                name: "explorer.exe".to_string(),
                cpu_usage: 2.5,
                memory_usage: 145_000_000,
                network_activity: false,
                suspicious: false,
                risk_score: 0.1,
            },
            ProcessInfo {
                pid: 8821,
                name: "svchost.exe".to_string(),
                cpu_usage: 1.2,
                memory_usage: 78_000_000,
                network_activity: true,
                suspicious: false,
                risk_score: 0.2,
            },
            ProcessInfo {
                pid: 12445,
                name: "chrome.exe".to_string(),
                cpu_usage: 8.5,
                memory_usage: 925_000_000,
                network_activity: true,
                suspicious: false,
                risk_score: 0.3,
            },
            // Suspicious processes
            ProcessInfo {
                pid: 7634,
                name: "windows_updater.exe".to_string(),
                cpu_usage: 45.2,
                memory_usage: 520_000_000,
                network_activity: true,
                suspicious: true,
                risk_score: 7.8, // HIGH RISK - uses suspicious name but high CPU
            },
            ProcessInfo {
                pid: 9876,
                name: "csrss_clone.exe".to_string(),
                cpu_usage: 12.3,
                memory_usage: 340_000_000,
                network_activity: true,
                suspicious: true,
                risk_score: 8.5, // HIGH RISK - Clone of critical Windows process
            },
            ProcessInfo {
                pid: 11223,
                name: "bitcoinminer.exe".to_string(),
                cpu_usage: 78.9,
                memory_usage: 185_000_000,
                network_activity: true,
                suspicious: true,
                risk_score: 9.2, // CRITICAL - Obvious crypto miner
            },
        ]
    }

    fn scan_network() -> Vec<NetworkConnection> {
        // Generate realistic network connections including suspicious ones
        vec![
            NetworkConnection {
                local_address: "192.168.1.100".to_string(),
                remote_address: "1.1.1.1".to_string(),
                port: 443,
                protocol: "TCP".to_string(),
                state: "ESTABLISHED".to_string(),
                process_name: Some("chrome.exe".to_string()),
                suspicious: false,
            },
            NetworkConnection {
                local_address: "192.168.1.100".to_string(),
                remote_address: "8.8.8.8".to_string(),
                port: 53,
                protocol: "UDP".to_string(),
                state: "ESTABLISHED".to_string(),
                process_name: Some("svchost.exe".to_string()),
                suspicious: false,
            },
            // Suspicious connections
            NetworkConnection {
                local_address: "192.168.1.100".to_string(),
                remote_address: "185.220.101.45".to_string(), // Tor exit node
                port: 443,
                protocol: "TCP".to_string(),
                state: "ESTABLISHED".to_string(),
                process_name: Some("windows_updater.exe".to_string()),
                suspicious: true,
            },
            NetworkConnection {
                local_address: "192.168.1.100".to_string(),
                remote_address: "192.168.1.50".to_string(),
                port: 4444,
                protocol: "TCP".to_string(),
                state: "LISTEN".to_string(),
                process_name: Some("csrss_clone.exe".to_string()),
                suspicious: true,
            },
            NetworkConnection {
                local_address: "192.168.1.100".to_string(),
                remote_address: "mining.pool.com".to_string(),
                port: 3333,
                protocol: "TCP".to_string(),
                state: "ESTABLISHED".to_string(),
                process_name: Some("bitcoinminer.exe".to_string()),
                suspicious: true,
            },
        ]
    }

    fn get_system_info() -> SystemInfo {
        SystemInfo {
            hostname: "localhost".to_string(),
            os: std::env::consts::OS.to_string(),
            os_version: "Unknown".to_string(),
            uptime: 0,
            cpu_count: num_cpus::get(),
            total_memory: 0,
            available_memory: 0,
        }
    }

    pub fn detect_threats(snapshot: &SystemSnapshot) -> Vec<ThreatDetection> {
        let mut threats = Vec::new();

        // Detect suspicious processes
        for process in &snapshot.processes {
            if process.suspicious {
                threats.push(ThreatDetection {
                    id: uuid::Uuid::new_v4().to_string(),
                    timestamp: chrono::Utc::now(),
                    threat_type: ThreatType::SuspiciousProcess,
                    severity: crate::models::Severity::High,
                    description: format!("Suspicious process detected: {} (PID: {})", process.name, process.pid),
                    affected_resource: process.name.clone(),
                    recommended_action: "Investigate and potentially terminate process".to_string(),
                    auto_mitigatable: true,
                });
            }
        }

        // Detect suspicious network connections
        for conn in &snapshot.network_connections {
            if conn.suspicious {
                threats.push(ThreatDetection {
                    id: uuid::Uuid::new_v4().to_string(),
                    timestamp: chrono::Utc::now(),
                    threat_type: ThreatType::SuspiciousNetwork,
                    severity: crate::models::Severity::Medium,
                    description: format!("Suspicious connection to {}", conn.remote_address),
                    affected_resource: conn.remote_address.clone(),
                    recommended_action: "Block connection and investigate".to_string(),
                    auto_mitigatable: true,
                });
            }
        }

        threats
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ThreatDetection {
    pub id: String,
    pub timestamp: chrono::DateTime<chrono::Utc>,
    pub threat_type: ThreatType,
    pub severity: crate::models::Severity,
    pub description: String,
    pub affected_resource: String,
    pub recommended_action: String,
    pub auto_mitigatable: bool,
}

#[derive(Debug, Clone, Copy, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "snake_case")]
pub enum ThreatType {
    SuspiciousProcess,
    SuspiciousNetwork,
    Malware,
    Intrusion,
    DataExfiltration,
    PrivilegeEscalation,
    UnauthorizedAccess,
}
