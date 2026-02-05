//! Sandbox execution framework for safe, controlled remediation actions

use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, Serialize, Deserialize, PartialEq)]
pub enum SandboxPolicy {
    /// Strict: No actual changes, simulation only
    Strict,
    /// Moderate: Changes only if pre-approved
    Moderate,
    /// Unrestricted: All changes allowed (disabled by default)
    Unrestricted,
}

#[derive(Debug, Clone, Copy, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "snake_case")]
pub enum ExecutionStatus {
    Pending,
    Approved,
    Running,
    Success,
    Failed,
    RolledBack,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ExecutionBox {
    pub action_id: String,
    pub action_description: String,
    pub policy: SandboxPolicy,
    pub status: ExecutionStatus,
    pub requires_approval: bool,
    pub timeout_seconds: u64,
}

impl ExecutionBox {
    pub fn new(action_id: String, description: String) -> Self {
        ExecutionBox {
            action_id,
            action_description: description,
            policy: SandboxPolicy::Strict,
            status: ExecutionStatus::Pending,
            requires_approval: true,
            timeout_seconds: 300,
        }
    }
    
    pub fn with_policy(mut self, policy: SandboxPolicy) -> Self {
        self.policy = policy;
        self
    }
    
    pub fn with_timeout(mut self, seconds: u64) -> Self {
        self.timeout_seconds = seconds;
        self
    }
    
    pub fn can_execute(&self) -> bool {
        match self.policy {
            SandboxPolicy::Strict => {
                tracing::info!("Execution blocked: sandbox policy is STRICT");
                false
            }
            SandboxPolicy::Moderate => self.status == ExecutionStatus::Approved,
            SandboxPolicy::Unrestricted => true,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ExecutionResult {
    pub action_id: String,
    pub success: bool,
    pub output: String,
    pub changes_made: Vec<String>,
    pub rollback_available: bool,
}

impl ExecutionResult {
    pub fn new(action_id: String, success: bool, output: String) -> Self {
        ExecutionResult {
            action_id,
            success,
            output,
            changes_made: Vec::new(),
            rollback_available: success,
        }
    }
}
