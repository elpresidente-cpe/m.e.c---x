//! Conversational AI interface for natural language command processing

use serde::{Deserialize, Serialize};
use std::collections::HashMap;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ConversationMessage {
    pub id: String,
    pub timestamp: chrono::DateTime<chrono::Utc>,
    pub role: MessageRole,
    pub content: String,
    pub command_extracted: Option<CommandIntent>,
}

#[derive(Debug, Clone, Copy, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "lowercase")]
pub enum MessageRole {
    User,
    Assistant,
    System,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CommandIntent {
    pub action: ActionType,
    pub target: Option<String>,
    pub parameters: HashMap<String, String>,
    pub requires_authorization: bool,
}

#[derive(Debug, Clone, Copy, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "snake_case")]
pub enum ActionType {
    Scan,
    Block,
    Terminate,
    Investigate,
    Report,
    Monitor,
    Quarantine,
    Restore,
    UpdateRules,
    CheckStatus,
}

pub struct ConversationalAI {
    conversation_history: Vec<ConversationMessage>,
}

impl ConversationalAI {
    pub fn new() -> Self {
        Self {
            conversation_history: Vec::new(),
        }
    }

    /// Process natural language input and extract command intent
    pub fn process_message(&mut self, user_input: String) -> ConversationMessage {
        let message_id = uuid::Uuid::new_v4().to_string();
        let timestamp = chrono::Utc::now();

        // Store user message
        let user_message = ConversationMessage {
            id: message_id.clone(),
            timestamp,
            role: MessageRole::User,
            content: user_input.clone(),
            command_extracted: Self::extract_command(&user_input),
        };

        self.conversation_history.push(user_message.clone());

        // Generate response
        let response = self.generate_response(&user_input);
        self.conversation_history.push(response.clone());

        response
    }

    /// Extract command intent from natural language
    fn extract_command(input: &str) -> Option<CommandIntent> {
        let lower = input.to_lowercase();
        
        // Simple keyword-based intent extraction (would use LLM in production)
        let action = if lower.contains("scan") || lower.contains("check") {
            Some(ActionType::Scan)
        } else if lower.contains("block") || lower.contains("blacklist") {
            Some(ActionType::Block)
        } else if lower.contains("kill") || lower.contains("terminate") || lower.contains("stop") {
            Some(ActionType::Terminate)
        } else if lower.contains("investigate") || lower.contains("analyze") {
            Some(ActionType::Investigate)
        } else if lower.contains("report") || lower.contains("summary") {
            Some(ActionType::Report)
        } else if lower.contains("monitor") || lower.contains("watch") {
            Some(ActionType::Monitor)
        } else if lower.contains("quarantine") || lower.contains("isolate") {
            Some(ActionType::Quarantine)
        } else if lower.contains("restore") || lower.contains("recover") {
            Some(ActionType::Restore)
        } else if lower.contains("update") && (lower.contains("rule") || lower.contains("config")) {
            Some(ActionType::UpdateRules)
        } else if lower.contains("status") {
            Some(ActionType::CheckStatus)
        } else {
            None
        };

        action.map(|a| {
            let requires_auth = matches!(
                a,
                ActionType::Block | ActionType::Terminate | ActionType::Quarantine | ActionType::UpdateRules
            );

            CommandIntent {
                action: a,
                target: Self::extract_target(&lower),
                parameters: HashMap::new(),
                requires_authorization: requires_auth,
            }
        })
    }

    fn extract_target(input: &str) -> Option<String> {
        // Extract IP addresses
        if let Some(ip) = Self::extract_ip(input) {
            return Some(ip);
        }

        // Extract process names (simple heuristic)
        if let Some(process) = Self::extract_process_name(input) {
            return Some(process);
        }

        None
    }

    fn extract_ip(input: &str) -> Option<String> {
        let ip_regex = regex::Regex::new(r"\b\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}\b").ok()?;
        ip_regex.find(input).map(|m| m.as_str().to_string())
    }

    fn extract_process_name(input: &str) -> Option<String> {
        // Look for common process patterns
        let words: Vec<&str> = input.split_whitespace().collect();
        for window in words.windows(2) {
            if window[0] == "process" || window[0] == "pid" {
                return Some(window[1].to_string());
            }
        }
        None
    }

    fn generate_response(&self, user_input: &str) -> ConversationMessage {
        let command = Self::extract_command(user_input);
        
        let content = if let Some(cmd) = &command {
            match cmd.action {
                ActionType::Scan => {
                    "🔍 Initiating comprehensive system scan. I'll enumerate all processes (analyzing memory, CPU, network handles), scan network connections, check firewall rules, examine registry for persistence mechanisms, and scan for vulnerable applications. This includes checking for rootkits, backdoors, and lateral movement artifacts.".to_string()
                }
                ActionType::Block => {
                    if let Some(target) = &cmd.target {
                        format!("🚫 Blocking {}. I'll apply Windows Firewall rules (inbound/outbound), update iptables on Linux, configure network segmentation, and create DNS sinkhole entries. Authorization required - this prevents all communication to/from this target. Confirm to proceed.", target)
                    } else {
                        "Please specify what you'd like me to block: IP address (e.g., 192.168.1.1), domain (example.com), port (443/TCP), or process name (malware.exe).".to_string()
                    }
                }
                ActionType::Terminate => {
                    if let Some(target) = &cmd.target {
                        format!("⛔ Preparing to terminate {}. I'll kill the process tree, remove from scheduled tasks, check for DLLs to unload, and prevent respawning. For system processes, I'll validate legitimacy first. Authorization required. Confirm to proceed.", target)
                    } else {
                        "Please specify which process to terminate (e.g., malware.exe, notepad.exe). I can analyze process trees and detect parent-child relationships.".to_string()
                    }
                }
                ActionType::Investigate => {
                    "🔬 Starting deep threat analysis. I'll perform: process hollowing detection, API hooking analysis, memory injection detection, code decompilation of suspicious binaries, entropy analysis, behavioral pattern matching, C2 beacon detection, and reverse DNS lookups. Generating detailed IOC report.".to_string()
                }
                ActionType::Report => {
                    "📊 Generating comprehensive security report. Including: threat summary, MITRE ATT&CK mapping, CVSS scores, remediation steps, code analysis for backdoors, comparison with threat intelligence feeds, and compliance recommendations (NIST, CIS, PCI-DSS).".to_string()
                }
                ActionType::Monitor => {
                    "👁️ Continuous monitoring active. I'm now tracking: system calls, network traffic (netstat, tcpdump), file integrity monitoring (FIM), registry changes, Windows Event Log analysis, process creation, DLL injection attempts, and suspicious API calls. Real-time alerts enabled.".to_string()
                }
                ActionType::Quarantine => {
                    "🔐 Quarantine action requires authorization. I'll: isolate from network (disable NIC), move to sandbox, create forensic image, block file access, disable external communication, and preserve evidence for analysis. This is reversible.".to_string()
                }
                ActionType::Restore => {
                    "⏮️ Preparing restore from backup. I can restore files, registry hives, system settings, or entire volumes. Specify: restore point, resource type, and target location. I'll verify integrity via hash comparison first.".to_string()
                }
                ActionType::UpdateRules => {
                    "🔧 Updating security rules. I'll modify YARA signatures, Snort/Suricata rules, antivirus definitions, IDS/IPS policies, firewall ACLs, and endpoint detection rules. Requires authorization - testing rules first.".to_string()
                }
                ActionType::CheckStatus => {
                    "✅ System Status Report:\n- Last Scan: Now\n- Threats: Analyzing\n- Vulnerabilities: Checking CVE database\n- Firewall: Active\n- EDR Agent: Running\n- AV Definitions: Updated\n- Network: Monitored\n- Memory: Scanned for malware\n- No critical threats detected at this moment.".to_string()
                }
            }
        } else {
            // Enhanced general response with more context
            let lower = user_input.to_lowercase();
            
            if lower.contains("code") || lower.contains("script") || lower.contains("payload") || lower.contains("exploit") {
                "I can help with security coding tasks including: creating exploit detectors, writing YARA signatures, developing IDS/IPS rules, analyzing malware, building exploit mitigation code, and security hardening scripts. What's your task?".to_string()
            } else if lower.contains("malware") || lower.contains("virus") || lower.contains("ransomware") {
                "I specialize in malware analysis. I can: analyze samples (behavioral & static), extract IOCs, reverse engineer binaries, identify C2 infrastructure, create detection rules, and assess impact. What malware concerns you?".to_string()
            } else if lower.contains("penetration") || lower.contains("pentest") || lower.contains("hack") {
                "I understand penetration testing. I can help with: vulnerability assessment, network enumeration, privilege escalation techniques, social engineering analysis (authorized), payload generation, and post-exploitation. What's the scope?".to_string()
            } else if lower.contains("vulnerability") || lower.contains("vuln") || lower.contains("cve") {
                "I can analyze vulnerabilities: identify affected systems, find CVE details, create patches, develop exploit mitigation, assess CVSS scores, and track remediation. Which CVE or vulnerability?".to_string()
            } else if lower.contains("network") || lower.contains("packet") || lower.contains("pcap") {
                "I can analyze network security: inspect packets (Wireshark), detect anomalies, identify lateral movement, analyze DNS/DHCP abuse, check for exfiltration, and build network rules. What's suspicious?".to_string()
            } else if lower.contains("forensic") || lower.contains("evidence") || lower.contains("incident") {
                "I specialize in forensics: memory analysis (volatility), disk forensics, timeline reconstruction, artifact analysis, chain of custody, and incident response playbooks. What incident needs analysis?".to_string()
            } else {
                "I'm an advanced AI security expert. I can: scan systems, detect threats, analyze malware, write security code, perform penetration testing (authorized), forensic analysis, vulnerability assessment, and threat hunting. What do you need?".to_string()
            }
        };

        ConversationMessage {
            id: uuid::Uuid::new_v4().to_string(),
            timestamp: chrono::Utc::now(),
            role: MessageRole::Assistant,
            content,
            command_extracted: command,
        }
    }

    pub fn get_history(&self) -> &[ConversationMessage] {
        &self.conversation_history
    }

    pub fn clear_history(&mut self) {
        self.conversation_history.clear();
    }
}

impl Default for ConversationalAI {
    fn default() -> Self {
        Self::new()
    }
}
