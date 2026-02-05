//! Analysis engines for logs, network traffic, and configurations

use crate::models::SecurityFinding;
use serde::{Deserialize, Serialize};
use async_trait::async_trait;

pub mod log_analyzer;
pub mod network_analyzer;
pub mod config_auditor;

pub use log_analyzer::*;
pub use network_analyzer::*;
pub use config_auditor::*;

/// Trait for pluggable security analyzers
#[async_trait]
pub trait SecurityAnalyzer: Send + Sync {
    /// Analyze input data and return findings
    async fn analyze(&self, input: &str) -> Result<Vec<SecurityFinding>, AnalysisError>;
    
    /// Get analyzer name
    fn name(&self) -> &str;
    
    /// Get analyzer description
    fn description(&self) -> &str;
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AnalysisError {
    pub message: String,
    pub code: String,
}

impl std::fmt::Display for AnalysisError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(f, "{}: {}", self.code, self.message)
    }
}

impl std::error::Error for AnalysisError {}
