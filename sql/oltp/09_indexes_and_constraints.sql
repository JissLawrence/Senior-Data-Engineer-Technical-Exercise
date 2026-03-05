-- ============================================================
-- File: 09_indexes_and_constraints.sql
--
-- Performance indexes for the most common query patterns:
-- - All open RAID items for a project
-- - All escalated risks across a portfolio
-- - RAID items by type, status and owner
-- - Audit trail for a specific RAID item
-- ============================================================

-- portfolio
CREATE INDEX idx_portfolio_status ON portfolio(status);

-- programme
CREATE INDEX idx_programme_portfolio ON programme(portfolio_id);
CREATE INDEX idx_programme_status    ON programme(status);

-- project
CREATE INDEX idx_project_programme   ON project(programme_id);
CREATE INDEX idx_project_portfolio   ON project(portfolio_id);
CREATE INDEX idx_project_rag         ON project(rag_status);
CREATE INDEX idx_project_status      ON project(status);

-- work_package
CREATE INDEX idx_wp_project          ON work_package(project_id);

-- raid_item  (most heavily queried table)
CREATE INDEX idx_raid_project        ON raid_item(project_id);
CREATE INDEX idx_raid_type           ON raid_item(raid_type);
CREATE INDEX idx_raid_status         ON raid_item(status);
CREATE INDEX idx_raid_owner          ON raid_item(owner_id);
CREATE INDEX idx_raid_escalated      ON raid_item(is_escalated) WHERE is_escalated = TRUE;
CREATE INDEX idx_raid_open           ON raid_item(project_id, raid_type, status)
    WHERE status IN ('Open','In Progress','Escalated');

-- risk_detail
CREATE INDEX idx_risk_score          ON risk_detail(risk_score DESC);
CREATE INDEX idx_risk_response       ON risk_detail(risk_response);

-- dependency_link
CREATE INDEX idx_dep_project         ON dependency_link(dependent_on_project_id);
CREATE INDEX idx_dep_direction       ON dependency_link(direction);
CREATE INDEX idx_dep_unconfirmed     ON dependency_link(confirmed) WHERE confirmed = FALSE;

-- raid_update (audit log)
CREATE INDEX idx_update_raid         ON raid_update(raid_id, update_timestamp DESC);
CREATE INDEX idx_update_escalation   ON raid_update(is_escalation_event) WHERE is_escalation_event = TRUE;


-- ── Useful views ─────────────────────────────────────────────────────────────

-- Portfolio risk summary: open/escalated risk counts by project
CREATE VIEW vw_portfolio_risk_summary AS
SELECT
    po.name                                         AS portfolio_name,
    pr.name                                         AS programme_name,
    pj.name                                         AS project_name,
    pj.rag_status,
    COUNT(ri.raid_id) FILTER (WHERE ri.raid_type = 'R' AND ri.status != 'Closed') AS open_risks,
    COUNT(ri.raid_id) FILTER (WHERE ri.raid_type = 'I' AND ri.status != 'Closed') AS open_issues,
    COUNT(ri.raid_id) FILTER (WHERE ri.raid_type = 'D' AND ri.status != 'Closed') AS open_dependencies,
    COUNT(ri.raid_id) FILTER (WHERE ri.is_escalated = TRUE)                         AS escalated_items,
    AVG(rd.risk_score) FILTER (WHERE ri.raid_type = 'R' AND ri.status != 'Closed') AS avg_risk_score
FROM project pj
JOIN portfolio po ON po.portfolio_id = pj.portfolio_id
LEFT JOIN programme pr ON pr.programme_id = pj.programme_id
LEFT JOIN raid_item ri ON ri.project_id = pj.project_id
LEFT JOIN risk_detail rd ON rd.raid_id = ri.raid_id
GROUP BY po.name, pr.name, pj.name, pj.rag_status;

COMMENT ON VIEW vw_portfolio_risk_summary IS 'Portfolio-level risk dashboard view: open risk/issue/dependency counts and average risk score per project.';


-- Unvalidated assumptions: assumptions not yet confirmed or refuted
CREATE VIEW vw_unvalidated_assumptions AS
SELECT
    pj.name             AS project_name,
    ri.title,
    ri.raised_date,
    ad.assumption_statement,
    ad.impact_if_false,
    ad.validation_date,
    sm.full_name        AS owner_name
FROM raid_item ri
JOIN project pj         ON pj.project_id = ri.project_id
JOIN assumption_detail ad ON ad.raid_id = ri.raid_id
LEFT JOIN staff_member sm ON sm.staff_id = ri.owner_id
WHERE ri.status != 'Closed'
  AND (ad.validation_outcome IS NULL OR ad.validation_outcome = 'Pending');

COMMENT ON VIEW vw_unvalidated_assumptions IS 'Assumptions not yet validated. Unvalidated assumptions are a leading indicator of future issues.';
