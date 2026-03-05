# Data Dictionary – RAID Log OLTP Schema

## `raid_item` – Core RAID item table

| Column | Type | Description | Source |
|--------|------|-------------|--------|
| `raid_id` | UUID | Unique identifier for the RAID item | Generated |
| `project_id` | UUID (FK) | Owning project | `project.project_id` |
| `wp_id` | UUID (FK, nullable) | Owning work package, if item raised at WP level | `work_package.wp_id` |
| `raid_type` | ENUM | R=Risk, A=Assumption, I=Issue, D=Dependency | RAAIDD taxonomy |
| `title` | VARCHAR(300) | Short summary of the item | User input |
| `description` | TEXT | Three-part structure: "There is a risk that `<threat>`, caused by `<event>`, resulting in `<impact>`" | Teal Book Ch.20.6.3.4 |
| `raised_date` | DATE | Date item was identified | User input |
| `raised_by` | UUID (FK) | Staff member who identified the risk | `staff_member.staff_id` |
| `owner_id` | UUID (FK) | Named individual responsible for response; must have authority/expertise | Teal Book Ch.20.6.3.4 |
| `status` | ENUM | Open / In Progress / Escalated / Mitigated / Closed / Transferred | Teal Book Ch.20.6.3 |
| `priority` | ENUM | Critical / High / Medium / Low | User input |
| `is_escalated` | BOOLEAN | TRUE when risk exceeds project tolerance and is escalated upwards | Teal Book Ch.20.6.3.7 |
| `closure_date` | DATE | Date item was closed | User input |
| `closure_reason` | TEXT | Why item was closed; retained for traceability | Teal Book Ch.20.6.3.8, Ch.23 |

---

## `risk_detail` – Risk-specific attributes (raid_type = 'R')

| Column | Type | Description | Source |
|--------|------|-------------|--------|
| `cause` | TEXT | Events/situations that are sources and drivers for the risk | Teal Book Ch.20.4 |
| `category` | VARCHAR | People, Security, Financial, Technical, etc. | Teal Book Ch.20.6.2.5 |
| `likelihood_score` | SMALLINT (1–5) | Probability of the risk occurring | Teal Book Ch.20.6.2.3 |
| `impact_score` | SMALLINT (1–5) | Effect on objectives if risk occurs | Teal Book Ch.20.6.2.3 |
| `risk_score` | SMALLINT (computed) | likelihood × impact | Computed column |
| `velocity` | VARCHAR | How quickly risk would materialise: Immediate/Short/Medium/Long | Teal Book Ch.20.6.3.5 |
| `risk_response` | ENUM | Avoid/Treat/Transfer/Accept/Share/Exploit/Enhance/Reject | Teal Book Table 20.1 |
| `mitigation_plan` | TEXT | Actions to reduce probability/impact | Teal Book Ch.20.6.3.6 |
| `contingency_plan` | TEXT | Actions if risk materialises | Teal Book Ch.20.6.3.6 |
| `residual_likelihood` | SMALLINT (1–5) | Likelihood after mitigations applied | Teal Book Ch.20.6.3.6 |
| `residual_impact` | SMALLINT (1–5) | Impact after mitigations applied | Teal Book Ch.20.6.3.6 |
| `target_rating` | SMALLINT (1–25) | Desired risk score after full response | Teal Book Ch.20.6.2.5 |

---

## `assumption_detail` – Assumption-specific attributes (raid_type = 'A')

| Column | Type | Description | Source |
|--------|------|-------------|--------|
| `assumption_statement` | TEXT | What has been assumed (taken as true without full evidence) | RAAIDD / Teal Book Ch.20.6.3.4 |
| `impact_if_false` | TEXT | Impact on project if assumption is proven incorrect | RAAIDD guidance |
| `validation_date` | DATE | When the assumption was validated | User input |
| `validated_by` | UUID (FK) | Staff member who performed validation | `staff_member.staff_id` |
| `validation_outcome` | VARCHAR | Confirmed / Refuted / Partially Confirmed / Pending | User input |

---

## `dependency_link` – Dependency-specific attributes (raid_type = 'D')

| Column | Type | Description | Source |
|--------|------|-------------|--------|
| `direction` | VARCHAR | Inbound (we depend on others) or Outbound (others depend on us) | RAAIDD guidance |
| `dependency_type` | VARCHAR | Data, Resource, Technology, Decision, etc. | User input |
| `owning_team` | VARCHAR | Team/organisation responsible for the dependency | User input |
| `agreed_delivery_date` | DATE | Agreed date for dependency to be fulfilled | User input |
| `confirmed` | BOOLEAN | Whether the dependency has been formally agreed | RAAIDD guidance |

---

## `raid_update` – Audit log

| Column | Type | Description | Source |
|--------|------|-------------|--------|
| `previous_status` | ENUM | Status before this change | Derived |
| `new_status` | ENUM | Status after this change | User input |
| `is_escalation_event` | BOOLEAN | TRUE if this update represents an escalation event | Teal Book Ch.20.6.3.7 |
| `escalated_to_level` | VARCHAR | Project / Programme / Portfolio | Teal Book Ch.20 hierarchy |
| `notes` | TEXT | Free text context for the change | User input |

> **Note:** The `raid_update` table is append-only. No updates or deletes are permitted, enforced by the application layer and Azure SQL row-security policy.

---

## OLAP: `fact_raid_snapshot` – Key measures

| Measure | Description |
|---------|-------------|
| `risk_score` | Snapshot-time value of likelihood × impact (may differ from current OLTP value) |
| `days_open` | snapshot_date − raised_date. Used for SLA and overdue tracking |
| `is_escalated` | Whether item was in escalated status at snapshot time |
| `is_overdue` | Whether closure_date had passed at snapshot time without closure |
