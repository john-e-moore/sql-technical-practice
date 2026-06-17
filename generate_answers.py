#!/usr/bin/env python3
"""Generate SQL interview answer document."""

from docx import Document
from docx.shared import Pt
from docx.enum.text import WD_PARAGRAPH_ALIGNMENT

ANSWERS = [
    {
        "id": "Q1",
        "title": "Latest member eligibility record",
        "pattern": "Deduplicate latest record per entity",
        "assumptions": [
            "One output row per member_id.",
            "Latest record = highest updated_at; tie-break with later effective_date.",
        ],
        "sql": """WITH ranked AS (
    SELECT
        member_id,
        plan_id,
        effective_date,
        termination_date,
        status,
        updated_at,
        ROW_NUMBER() OVER (
            PARTITION BY member_id
            ORDER BY updated_at DESC, effective_date DESC
        ) AS rn
    FROM eligibility
)
SELECT
    member_id,
    plan_id,
    effective_date,
    termination_date,
    status,
    updated_at
FROM ranked
WHERE rn = 1;""",
        "validation": [
            "Output row count should equal COUNT(DISTINCT member_id) in eligibility.",
            "Spot-check members with multiple rows to confirm the chosen version.",
        ],
    },
    {
        "id": "Q2",
        "title": "Latest pharmacy profile",
        "pattern": "Deduplicate latest record per entity",
        "assumptions": [
            "One output row per pharmacy_id.",
            "Current profile = row with latest updated_at.",
        ],
        "sql": """WITH ranked AS (
    SELECT
        pharmacy_id,
        pharmacy_name,
        chain_name,
        state,
        network_status,
        updated_at,
        ROW_NUMBER() OVER (
            PARTITION BY pharmacy_id
            ORDER BY updated_at DESC
        ) AS rn
    FROM pharmacies
)
SELECT
    pharmacy_id,
    pharmacy_name,
    chain_name,
    state,
    network_status,
    updated_at
FROM ranked
WHERE rn = 1;""",
        "validation": [
            "Output row count should equal COUNT(DISTINCT pharmacy_id).",
            "Confirm no duplicate pharmacy_id values in the result.",
        ],
    },
    {
        "id": "Q3",
        "title": "Latest claim adjustment version",
        "pattern": "Deduplicate latest record per entity",
        "assumptions": [
            "One output row per claim_id.",
            "Latest version = highest adjudicated_at.",
        ],
        "sql": """WITH ranked AS (
    SELECT
        claim_id,
        member_id,
        drug_id,
        pharmacy_id,
        fill_date,
        status,
        paid_amount,
        adjudicated_at,
        ROW_NUMBER() OVER (
            PARTITION BY claim_id
            ORDER BY adjudicated_at DESC
        ) AS rn
    FROM claims
)
SELECT
    claim_id,
    member_id,
    drug_id,
    pharmacy_id,
    fill_date,
    status,
    paid_amount,
    adjudicated_at
FROM ranked
WHERE rn = 1;""",
        "validation": [
            "Compare to Q13 duplicate claim_id report to understand version volume.",
            "Paid totals should reconcile after deduplication if using this as a prep step.",
        ],
    },
    {
        "id": "Q4",
        "title": "Monthly paid claim volume and cost",
        "pattern": "Aggregate by month",
        "assumptions": [
            "Paid claims only: status = 'PAID'.",
            "One row per claim (deduplicate first if claim versions exist).",
            "claim_month derived from fill_date.",
        ],
        "sql": """SELECT
    DATE_TRUNC('month', fill_date)::DATE AS claim_month,
    COUNT(*) AS claim_count,
    COUNT(DISTINCT member_id) AS member_count,
    SUM(paid_amount) AS total_paid_amount,
    AVG(paid_amount) AS avg_paid_per_claim
FROM claims
WHERE status = 'PAID'
GROUP BY 1
ORDER BY 1;""",
        "validation": [
            "Sum of claim_count across months should equal paid claim row count.",
            "member_count is not additive across months (same member can appear in multiple months).",
        ],
    },
    {
        "id": "Q5",
        "title": "Monthly generic vs brand utilization",
        "pattern": "Aggregate by month",
        "assumptions": [
            "Paid claims only.",
            "drug_type comes from drugs dimension via drug_id.",
        ],
        "sql": """SELECT
    DATE_TRUNC('month', c.fill_date)::DATE AS claim_month,
    d.drug_type,
    COUNT(*) AS claim_count,
    COUNT(DISTINCT c.member_id) AS member_count,
    SUM(c.paid_amount) AS total_paid_amount
FROM claims c
INNER JOIN drugs d
    ON c.drug_id = d.drug_id
WHERE c.status = 'PAID'
GROUP BY 1, 2
ORDER BY 1, 2;""",
        "validation": [
            "Totals by month should match Q4 when summed across drug_type.",
            "Check for claims with drug_id missing from drugs (would drop with inner join).",
        ],
    },
    {
        "id": "Q6",
        "title": "Monthly active eligibility by plan",
        "pattern": "Aggregate by month",
        "assumptions": [
            "calendar_months has one row per month in 2025.",
            "Active overlap: effective_date <= month_end AND (termination_date IS NULL OR termination_date > month_start).",
            "No status filter unless business rules require ACTIVE only.",
        ],
        "sql": """SELECT
    cm.month_start,
    e.plan_id,
    COUNT(DISTINCT e.member_id) AS active_member_count
FROM calendar_months cm
INNER JOIN eligibility e
    ON e.effective_date <= cm.month_end
   AND (e.termination_date IS NULL OR e.termination_date > cm.month_start)
WHERE cm.month_start >= '2025-01-01'
  AND cm.month_start < '2026-01-01'
GROUP BY 1, 2
ORDER BY 1, 2;""",
        "validation": [
            "A member active all year should appear in every month for their plan.",
            "Compare adding status = 'ACTIVE' if eligibility includes inactive rows.",
        ],
    },
    {
        "id": "Q7",
        "title": "Claims enriched with member and plan attributes",
        "pattern": "Join dimensions to facts",
        "assumptions": [
            "Paid claims only.",
            "Inner joins preserve only claims with matching member and plan rows.",
            "claims.plan_id is populated at claim time.",
        ],
        "sql": """SELECT
    c.claim_id,
    c.fill_date,
    c.paid_amount,
    c.member_id,
    m.member_state,
    c.plan_id,
    p.plan_name
FROM claims c
INNER JOIN members m
    ON c.member_id = m.member_id
INNER JOIN plans p
    ON c.plan_id = p.plan_id
WHERE c.status = 'PAID';""",
        "validation": [
            "Row count should match paid claims with both member and plan matches.",
            "Compare to Q10 to quantify claims missing member rows.",
        ],
    },
    {
        "id": "Q8",
        "title": "Pharmacy network cost by state",
        "pattern": "Join dimensions to facts",
        "assumptions": [
            "Paid claims only.",
            "Inner join drops claims without a matching pharmacy.",
        ],
        "sql": """SELECT
    ph.state,
    ph.network_status,
    COUNT(*) AS claim_count,
    SUM(c.paid_amount) AS total_paid_amount
FROM claims c
INNER JOIN pharmacies ph
    ON c.pharmacy_id = ph.pharmacy_id
WHERE c.status = 'PAID'
GROUP BY 1, 2
ORDER BY 1, 2;""",
        "validation": [
            "Left join variant would reveal claims missing pharmacy dimension rows.",
            "Totals should reconcile with overall paid claim spend minus unmatched claims.",
        ],
    },
    {
        "id": "Q9",
        "title": "Drug-level paid amount by therapeutic class",
        "pattern": "Join dimensions to facts",
        "assumptions": [
            "Paid claims with fill_date in calendar year 2025.",
            "paid_amount is net of reversals.",
        ],
        "sql": """SELECT
    d.therapeutic_class,
    COUNT(*) AS claim_count,
    SUM(c.paid_amount) AS total_paid_amount
FROM claims c
INNER JOIN drugs d
    ON c.drug_id = d.drug_id
WHERE c.status = 'PAID'
  AND c.fill_date >= '2025-01-01'
  AND c.fill_date < '2026-01-01'
GROUP BY 1
ORDER BY total_paid_amount DESC;""",
        "validation": [
            "Sum of total_paid_amount should match 2025 paid spend for matched claims.",
            "NULL therapeutic_class rows indicate incomplete drug dimension data.",
        ],
    },
    {
        "id": "Q10",
        "title": "Claims missing member dimension rows",
        "pattern": "Detect missing records with left join",
        "assumptions": [
            "Left join from claims to members.",
            "Missing = members.member_id IS NULL after join.",
            "Paid claims only.",
        ],
        "sql": """SELECT
    c.claim_id,
    c.member_id,
    c.fill_date,
    c.paid_amount
FROM claims c
LEFT JOIN members m
    ON c.member_id = m.member_id
WHERE c.status = 'PAID'
  AND m.member_id IS NULL;""",
        "validation": [
            "Should be zero in a clean warehouse; any rows are data quality issues.",
            "Confirm member_id is not blank vs truly absent from members.",
        ],
    },
    {
        "id": "Q11",
        "title": "Eligible members with no claims",
        "pattern": "Detect missing records with left join",
        "assumptions": [
            "Active eligibility: status = 'ACTIVE'.",
            "Member active in 2025: effective_date <= 2025-12-31 and termination null or after 2025-01-01.",
            "No paid claims in 2025.",
        ],
        "sql": """WITH active_eligible_2025 AS (
    SELECT DISTINCT
        e.member_id,
        e.plan_id
    FROM eligibility e
    WHERE e.status = 'ACTIVE'
      AND e.effective_date <= '2025-12-31'
      AND (e.termination_date IS NULL OR e.termination_date >= '2025-01-01')
),
members_with_paid_claims_2025 AS (
    SELECT DISTINCT member_id
    FROM claims
    WHERE status = 'PAID'
      AND fill_date >= '2025-01-01'
      AND fill_date < '2026-01-01'
)
SELECT
    ae.member_id,
    ae.plan_id
FROM active_eligible_2025 ae
LEFT JOIN members_with_paid_claims_2025 mc
    ON ae.member_id = mc.member_id
WHERE mc.member_id IS NULL;""",
        "validation": [
            "Members with only reversed/non-paid claims should still appear.",
            "Members enrolled mid-year with no fills are expected in this result.",
        ],
    },
    {
        "id": "Q12",
        "title": "Drugs never filled",
        "pattern": "Detect missing records with left join",
        "assumptions": [
            "Left join from drugs to paid claims.",
            "Never filled = no matching paid claim row.",
        ],
        "sql": """SELECT
    d.drug_id,
    d.drug_name,
    d.therapeutic_class
FROM drugs d
LEFT JOIN claims c
    ON d.drug_id = c.drug_id
   AND c.status = 'PAID'
WHERE c.claim_id IS NULL;""",
        "validation": [
            "Use LEFT JOIN with paid filter in the join condition, not the WHERE clause.",
            "Large drug catalogs may have many never-filled NDCs; that is expected.",
        ],
    },
    {
        "id": "Q13",
        "title": "Duplicate claim identifiers",
        "pattern": "Find duplicate keys",
        "assumptions": [
            "Do not deduplicate; detect duplicate claim_id values as-is.",
        ],
        "sql": """SELECT
    claim_id,
    COUNT(*) AS row_count
FROM claims
GROUP BY claim_id
HAVING COUNT(*) > 1
ORDER BY row_count DESC, claim_id;""",
        "validation": [
            "High row_count may indicate adjustment chains, not bad data.",
            "Cross-check adjudicated_at spread for duplicate claim_ids.",
        ],
    },
    {
        "id": "Q14",
        "title": "Duplicate active eligibility rows",
        "pattern": "Find duplicate keys",
        "assumptions": [
            "Filter to status = 'ACTIVE'.",
            "Duplicate grain: member_id + plan_id + effective_date.",
        ],
        "sql": """SELECT
    member_id,
    plan_id,
    effective_date,
    COUNT(*) AS row_count
FROM eligibility
WHERE status = 'ACTIVE'
GROUP BY 1, 2, 3
HAVING COUNT(*) > 1
ORDER BY row_count DESC, member_id, plan_id, effective_date;""",
        "validation": [
            "Inspect tied rows for differing termination_date or updated_at.",
            "True duplicates vs legitimate overlapping corrections.",
        ],
    },
    {
        "id": "Q15",
        "title": "Duplicate NDCs in drug dimension",
        "pattern": "Find duplicate keys",
        "assumptions": [
            "ndc should be unique; find ndc with more than one row.",
        ],
        "sql": """SELECT
    ndc,
    COUNT(*) AS row_count,
    COUNT(DISTINCT drug_name) AS distinct_drug_name_count
FROM drugs
GROUP BY ndc
HAVING COUNT(*) > 1
ORDER BY row_count DESC, ndc;""",
        "validation": [
            "distinct_drug_name_count > 1 indicates conflicting names for same NDC.",
            "May need survivorship rules before joining to claims.",
        ],
    },
    {
        "id": "Q16",
        "title": "Cumulative paid amount by member",
        "pattern": "Calculate rolling or cumulative metrics",
        "assumptions": [
            "Paid claims only.",
            "Window partitioned by member_id, ordered by fill_date then claim_id.",
        ],
        "sql": """SELECT
    claim_id,
    member_id,
    fill_date,
    paid_amount,
    SUM(paid_amount) OVER (
        PARTITION BY member_id
        ORDER BY fill_date, claim_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_paid_amount
FROM claims
WHERE status = 'PAID'
ORDER BY member_id, fill_date, claim_id;""",
        "validation": [
            "Final cumulative per member should equal SUM(paid_amount) for that member.",
            "Same-day claims ordered deterministically by claim_id.",
        ],
    },
    {
        "id": "Q17",
        "title": "Three-month rolling plan cost",
        "pattern": "Calculate rolling or cumulative metrics",
        "assumptions": [
            "Aggregate to plan_id + claim_month first.",
            "3-month rolling = current month plus two prior months.",
        ],
        "sql": """WITH monthly_plan AS (
    SELECT
        plan_id,
        DATE_TRUNC('month', fill_date)::DATE AS claim_month,
        SUM(paid_amount) AS total_paid_amount
    FROM claims
    WHERE status = 'PAID'
    GROUP BY 1, 2
)
SELECT
    plan_id,
    claim_month,
    total_paid_amount,
    SUM(total_paid_amount) OVER (
        PARTITION BY plan_id
        ORDER BY claim_month
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ) AS rolling_3mo_total_paid_amount
FROM monthly_plan
ORDER BY plan_id, claim_month;""",
        "validation": [
            "First two months per plan have partial windows (1 and 2 months of history).",
            "Monthly totals should reconcile to Q4 grouped by plan if extended.",
        ],
    },
    {
        "id": "Q18",
        "title": "Running claim count by pharmacy",
        "pattern": "Calculate rolling or cumulative metrics",
        "assumptions": [
            "Paid claims only.",
            "Running count ordered by fill_date, claim_id within pharmacy_id.",
        ],
        "sql": """SELECT
    claim_id,
    pharmacy_id,
    fill_date,
    COUNT(*) OVER (
        PARTITION BY pharmacy_id
        ORDER BY fill_date, claim_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_claim_count
FROM claims
WHERE status = 'PAID'
ORDER BY pharmacy_id, fill_date, claim_id;""",
        "validation": [
            "Max running_claim_count per pharmacy should equal total paid claims there.",
            "Tie-break on claim_id ensures stable ordering.",
        ],
    },
    {
        "id": "Q19",
        "title": "High-cost claim flag",
        "pattern": "Use CASE WHEN for flags",
        "assumptions": [
            "Paid claims only.",
            "Threshold inclusive: paid_amount >= 1000.",
        ],
        "sql": """SELECT
    claim_id,
    member_id,
    paid_amount,
    CASE
        WHEN paid_amount >= 1000 THEN 1
        ELSE 0
    END AS high_cost_flag
FROM claims
WHERE status = 'PAID';""",
        "validation": [
            "SUM(high_cost_flag) should equal COUNT(*) WHERE paid_amount >= 1000.",
            "Do not filter out low-cost rows; flag all paid claims.",
        ],
    },
    {
        "id": "Q20",
        "title": "Member age band at claim fill",
        "pattern": "Use CASE WHEN for flags",
        "assumptions": [
            "Paid claims only.",
            "Age at fill_date using Snowflake DATEDIFF in years.",
            "Birthday not yet reached in fill year reduces age by convention here via date diff.",
        ],
        "sql": """SELECT
    c.claim_id,
    c.member_id,
    c.fill_date,
    m.birth_date,
    CASE
        WHEN DATEDIFF('year', m.birth_date, c.fill_date) < 18 THEN '0-17'
        WHEN DATEDIFF('year', m.birth_date, c.fill_date) BETWEEN 18 AND 34 THEN '18-34'
        WHEN DATEDIFF('year', m.birth_date, c.fill_date) BETWEEN 35 AND 64 THEN '35-64'
        ELSE '65+'
    END AS age_band
FROM claims c
INNER JOIN members m
    ON c.member_id = m.member_id
WHERE c.status = 'PAID';""",
        "validation": [
            "Spot-check edge cases around birthdays and leap years.",
            "Some teams use FLOOR(DATEDIFF('day', birth_date, fill_date) / 365.25) instead.",
        ],
    },
    {
        "id": "Q21",
        "title": "Retail vs mail order channel flag",
        "pattern": "Use CASE WHEN for flags",
        "assumptions": [
            "Paid claims only.",
            "MAIL when pharmacy_type = 'MAIL_ORDER'; otherwise RETAIL.",
            "NULL pharmacy_type classified as RETAIL unless business rules say otherwise.",
        ],
        "sql": """SELECT
    c.claim_id,
    c.pharmacy_id,
    ph.pharmacy_type,
    CASE
        WHEN ph.pharmacy_type = 'MAIL_ORDER' THEN 'MAIL'
        ELSE 'RETAIL'
    END AS channel
FROM claims c
INNER JOIN pharmacies ph
    ON c.pharmacy_id = ph.pharmacy_id
WHERE c.status = 'PAID';""",
        "validation": [
            "Discuss NULL pharmacy_type handling with interviewer.",
            "Left join would expose claims missing pharmacy rows.",
        ],
    },
    {
        "id": "Q22",
        "title": "Top 3 drugs by paid amount per plan",
        "pattern": "Top-N per group",
        "assumptions": [
            "Paid claims in 2025.",
            "Aggregate to plan_id + drug_id before ranking.",
            "Top 3 by total_paid_amount within each plan_id.",
        ],
        "sql": """WITH plan_drug_totals AS (
    SELECT
        c.plan_id,
        c.drug_id,
        d.drug_name,
        SUM(c.paid_amount) AS total_paid_amount
    FROM claims c
    INNER JOIN drugs d
        ON c.drug_id = d.drug_id
    WHERE c.status = 'PAID'
      AND c.fill_date >= '2025-01-01'
      AND c.fill_date < '2026-01-01'
    GROUP BY 1, 2, 3
),
ranked AS (
    SELECT
        plan_id,
        drug_id,
        drug_name,
        total_paid_amount,
        ROW_NUMBER() OVER (
            PARTITION BY plan_id
            ORDER BY total_paid_amount DESC, drug_id
        ) AS rank_in_plan
    FROM plan_drug_totals
)
SELECT
    plan_id,
    drug_id,
    drug_name,
    total_paid_amount,
    rank_in_plan
FROM ranked
WHERE rank_in_plan <= 3
ORDER BY plan_id, rank_in_plan;""",
        "validation": [
            "Use ROW_NUMBER for exactly 3 rows; RANK/DENSE_RANK allow ties beyond 3.",
            "Tie-break on drug_id for deterministic ordering.",
        ],
    },
    {
        "id": "Q23",
        "title": "Highest-volume pharmacies by state",
        "pattern": "Top-N per group",
        "assumptions": [
            "Paid claims in 2025.",
            "Aggregate claim_count by pharmacy before ranking within state.",
            "Top 5 per state.",
        ],
        "sql": """WITH pharmacy_counts AS (
    SELECT
        ph.state,
        ph.pharmacy_id,
        ph.pharmacy_name,
        COUNT(*) AS claim_count
    FROM claims c
    INNER JOIN pharmacies ph
        ON c.pharmacy_id = ph.pharmacy_id
    WHERE c.status = 'PAID'
      AND c.fill_date >= '2025-01-01'
      AND c.fill_date < '2026-01-01'
    GROUP BY 1, 2, 3
),
ranked AS (
    SELECT
        state,
        pharmacy_id,
        pharmacy_name,
        claim_count,
        ROW_NUMBER() OVER (
            PARTITION BY state
            ORDER BY claim_count DESC, pharmacy_id
        ) AS rank_in_state
    FROM pharmacy_counts
)
SELECT
    state,
    pharmacy_id,
    pharmacy_name,
    claim_count,
    rank_in_state
FROM ranked
WHERE rank_in_state <= 5
ORDER BY state, rank_in_state;""",
        "validation": [
            "States with fewer than 5 pharmacies return fewer rows.",
            "Claim count is claim rows, not distinct members.",
        ],
    },
    {
        "id": "Q24",
        "title": "Most expensive therapeutic classes per month",
        "pattern": "Top-N per group",
        "assumptions": [
            "Paid claims in 2025.",
            "Aggregate to claim_month + therapeutic_class before ranking.",
            "Top 3 therapeutic classes by total_paid_amount per month.",
        ],
        "sql": """WITH monthly_class_totals AS (
    SELECT
        DATE_TRUNC('month', c.fill_date)::DATE AS claim_month,
        d.therapeutic_class,
        SUM(c.paid_amount) AS total_paid_amount
    FROM claims c
    INNER JOIN drugs d
        ON c.drug_id = d.drug_id
    WHERE c.status = 'PAID'
      AND c.fill_date >= '2025-01-01'
      AND c.fill_date < '2026-01-01'
    GROUP BY 1, 2
),
ranked AS (
    SELECT
        claim_month,
        therapeutic_class,
        total_paid_amount,
        ROW_NUMBER() OVER (
            PARTITION BY claim_month
            ORDER BY total_paid_amount DESC, therapeutic_class
        ) AS rank_in_month
    FROM monthly_class_totals
)
SELECT
    claim_month,
    therapeutic_class,
    total_paid_amount,
    rank_in_month
FROM ranked
WHERE rank_in_month <= 3
ORDER BY claim_month, rank_in_month;""",
        "validation": [
            "Monthly totals across all classes should match Q9 when grouped by month.",
            "Ties at rank 3 need ROW_NUMBER vs RANK discussion.",
        ],
    },
]


def add_code_block(doc, code: str) -> None:
    for line in code.split("\n"):
        p = doc.add_paragraph(line)
        p.style = "No Spacing"
        for run in p.runs:
            run.font.name = "Consolas"
            run.font.size = Pt(9)


def build_document(output_path: str) -> None:
    doc = Document()

    title = doc.add_heading("SQL Live Coding Answers: PBM / Healthcare Interview Questions", level=0)
    title.alignment = WD_PARAGRAPH_ALIGNMENT.CENTER

    doc.add_paragraph(
        "Answers for all 24 practice questions. SQL uses Snowflake syntax as specified in the "
        "question document. Each answer includes assumptions, the query, and validation notes."
    )

    current_pattern = None
    for answer in ANSWERS:
        pattern = answer["pattern"]
        if pattern != current_pattern:
            doc.add_heading(pattern, level=1)
            current_pattern = pattern

        doc.add_heading(f"{answer['id']}. {answer['title']}", level=2)

        doc.add_heading("Assumptions", level=3)
        for item in answer["assumptions"]:
            doc.add_paragraph(item, style="List Bullet")

        doc.add_heading("SQL", level=3)
        add_code_block(doc, answer["sql"])

        doc.add_heading("Validation", level=3)
        for item in answer["validation"]:
            doc.add_paragraph(item, style="List Bullet")

    doc.save(output_path)


if __name__ == "__main__":
    build_document("answers/pbm_sql_interview_practice_answers.docx")
    print("Wrote answers/pbm_sql_interview_practice_answers.docx")
