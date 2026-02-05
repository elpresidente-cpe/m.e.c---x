//! Recommendation engine for prioritizing and suggesting remediations

use crate::models::{SecurityFinding, Severity};
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RiskScore {
    pub finding_id: String,
    pub cvss_score: f32,
    pub business_impact: f32,
    pub remediation_difficulty: f32,
    pub priority_score: f32, // Composite score for prioritization
}

pub struct RecommendationEngine;

impl RecommendationEngine {
    /// Calculate risk score based on severity, impact, and remediation effort
    pub fn calculate_risk_score(
        finding: &SecurityFinding,
        business_impact: f32,
        remediation_difficulty: f32,
    ) -> RiskScore {
        let severity_score = match finding.severity {
            Severity::Critical => 10.0,
            Severity::High => 8.0,
            Severity::Medium => 5.0,
            Severity::Low => 2.0,
            Severity::Info => 1.0,
        };
        
        // Priority = (Severity * BusinessImpact) / RemediationDifficulty
        let priority_score =
            (severity_score * business_impact.max(0.1)) / remediation_difficulty.max(0.1);
        
        RiskScore {
            finding_id: finding.id.to_string(),
            cvss_score: severity_score,
            business_impact,
            remediation_difficulty,
            priority_score,
        }
    }
    
    /// Prioritize findings by risk
    pub fn prioritize_findings(findings: Vec<SecurityFinding>) -> Vec<SecurityFinding> {
        let mut scored_findings: Vec<_> = findings
            .into_iter()
            .map(|f| {
                let impact = match f.severity {
                    Severity::Critical => 1.0,
                    Severity::High => 0.8,
                    Severity::Medium => 0.5,
                    Severity::Low => 0.2,
                    Severity::Info => 0.1,
                };
                (f, impact)
            })
            .collect();
        
        scored_findings.sort_by(|a, b| {
            b.1.partial_cmp(&a.1)
                .unwrap_or(std::cmp::Ordering::Equal)
        });
        
        scored_findings.into_iter().map(|(f, _)| f).collect()
    }
}

#[derive(Debug, Serialize, Deserialize)]
pub struct RemediationPlan {
    pub finding_id: String,
    pub steps: Vec<RemediationStep>,
    pub estimated_effort: String,
    pub risk_level: String,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct RemediationStep {
    pub sequence: usize,
    pub action: String,
    pub verification: String,
    pub rollback: Option<String>,
}
