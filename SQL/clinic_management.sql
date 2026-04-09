-- Clinic Management SQL Queries
-- Submitted by: Shivam Mirajgave

-- Params used: :target_year, :month_start, :month_end

-- Q1: revenue by sales channel for a given year
SELECT
    cs.sales_channel,
    SUM(cs.amount) AS total_revenue
FROM clinic_sales cs
WHERE cs.datetime >= MAKE_DATE(:target_year, 1, 1)
  AND cs.datetime < MAKE_DATE(:target_year + 1, 1, 1)
GROUP BY cs.sales_channel
ORDER BY total_revenue DESC, cs.sales_channel;


-- Q2: top 10 most valuable customers for a given year
SELECT
    c.uid,
    c.name,
    SUM(cs.amount) AS total_spent
FROM clinic_sales cs
JOIN customer c
    ON c.uid = cs.uid
WHERE cs.datetime >= MAKE_DATE(:target_year, 1, 1)
  AND cs.datetime < MAKE_DATE(:target_year + 1, 1, 1)
GROUP BY c.uid, c.name
ORDER BY total_spent DESC, c.uid
LIMIT 10;


-- Q3: month-wise revenue, expense, profit, and status
WITH monthly_revenue AS (
    SELECT
        DATE_TRUNC('month', cs.datetime) AS month_start,
        SUM(cs.amount) AS revenue
    FROM clinic_sales cs
    WHERE cs.datetime >= MAKE_DATE(:target_year, 1, 1)
      AND cs.datetime < MAKE_DATE(:target_year + 1, 1, 1)
    GROUP BY DATE_TRUNC('month', cs.datetime)
),
monthly_expense AS (
    SELECT
        DATE_TRUNC('month', e.datetime) AS month_start,
        SUM(e.amount) AS expense
    FROM expenses e
    WHERE e.datetime >= MAKE_DATE(:target_year, 1, 1)
      AND e.datetime < MAKE_DATE(:target_year + 1, 1, 1)
    GROUP BY DATE_TRUNC('month', e.datetime)
),
all_months AS (
    SELECT month_start FROM monthly_revenue
    UNION
    SELECT month_start FROM monthly_expense
)
SELECT
    am.month_start,
    COALESCE(mr.revenue, 0) AS revenue,
    COALESCE(me.expense, 0) AS expense,
    COALESCE(mr.revenue, 0) - COALESCE(me.expense, 0) AS profit,
    CASE
        WHEN COALESCE(mr.revenue, 0) - COALESCE(me.expense, 0) >= 0 THEN 'profitable'
        ELSE 'not-profitable'
    END AS status
FROM all_months am
LEFT JOIN monthly_revenue mr
    ON mr.month_start = am.month_start
LEFT JOIN monthly_expense me
    ON me.month_start = am.month_start
ORDER BY am.month_start;


-- Q4: most profitable clinic in each city for a given month
WITH clinic_month_profit AS (
    SELECT
        c.city,
        c.cid,
        c.clinic_name,
        COALESCE(SUM(cs.amount), 0) AS revenue,
        COALESCE((
            SELECT SUM(e.amount)
            FROM expenses e
            WHERE e.cid = c.cid
              AND e.datetime >= :month_start
              AND e.datetime < :month_end
        ), 0) AS expense
    FROM clinics c
    LEFT JOIN clinic_sales cs
        ON cs.cid = c.cid
       AND cs.datetime >= :month_start
       AND cs.datetime < :month_end
    GROUP BY c.city, c.cid, c.clinic_name
),
ranked_city_clinic AS (
    SELECT
        cmp.city,
        cmp.cid,
        cmp.clinic_name,
        cmp.revenue,
        cmp.expense,
        cmp.revenue - cmp.expense AS profit,
        ROW_NUMBER() OVER (
            PARTITION BY cmp.city
            ORDER BY (cmp.revenue - cmp.expense) DESC, cmp.cid
        ) AS rn
    FROM clinic_month_profit cmp
)
SELECT
    rcc.city,
    rcc.cid,
    rcc.clinic_name,
    rcc.revenue,
    rcc.expense,
    rcc.profit
FROM ranked_city_clinic rcc
WHERE rcc.rn = 1
ORDER BY rcc.city, rcc.cid;


-- Q5: second least profitable clinic in each state for a given month
WITH clinic_month_profit AS (
    SELECT
        c.state,
        c.cid,
        c.clinic_name,
        COALESCE(SUM(cs.amount), 0) AS revenue,
        COALESCE((
            SELECT SUM(e.amount)
            FROM expenses e
            WHERE e.cid = c.cid
              AND e.datetime >= :month_start
              AND e.datetime < :month_end
        ), 0) AS expense
    FROM clinics c
    LEFT JOIN clinic_sales cs
        ON cs.cid = c.cid
       AND cs.datetime >= :month_start
       AND cs.datetime < :month_end
    GROUP BY c.state, c.cid, c.clinic_name
),
ranked_state_clinic AS (
    SELECT
        cmp.state,
        cmp.cid,
        cmp.clinic_name,
        cmp.revenue,
        cmp.expense,
        cmp.revenue - cmp.expense AS profit,
        DENSE_RANK() OVER (
            PARTITION BY cmp.state
            ORDER BY (cmp.revenue - cmp.expense) ASC, cmp.cid
        ) AS rnk
    FROM clinic_month_profit cmp
)
SELECT
    rsc.state,
    rsc.cid,
    rsc.clinic_name,
    rsc.revenue,
    rsc.expense,
    rsc.profit
FROM ranked_state_clinic rsc
WHERE rsc.rnk = 2
ORDER BY rsc.state, rsc.cid;
