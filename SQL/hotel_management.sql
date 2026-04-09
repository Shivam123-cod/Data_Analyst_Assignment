-- Hotel Management SQL Queries
-- Submitted by: Shivam Mirajgave

-- Q1: last booked room by user
WITH ranked_bookings AS (
    SELECT
        b.user_id,
        b.room_no,
        b.booking_date,
        ROW_NUMBER() OVER (
            PARTITION BY b.user_id
            ORDER BY b.booking_date DESC, b.booking_id DESC
        ) AS rn
    FROM bookings b
)
SELECT
    rb.user_id,
    rb.room_no AS last_booked_room_no
FROM ranked_bookings rb
WHERE rb.rn = 1
ORDER BY rb.user_id;


-- Q2: booking totals for Nov 2021
SELECT
    b.booking_id,
    COALESCE(SUM(bc.item_quantity * i.item_rate), 0) AS total_billing_amount
FROM bookings b
LEFT JOIN booking_commercials bc
    ON bc.booking_id = b.booking_id
LEFT JOIN items i
    ON i.item_id = bc.item_id
WHERE b.booking_date >= '2021-11-01'
  AND b.booking_date < '2021-12-01'
GROUP BY b.booking_id
ORDER BY b.booking_id;


-- Q3: Oct 2021 bills above 1000
WITH october_bill_totals AS (
    SELECT
        bc.bill_id,
        SUM(bc.item_quantity * i.item_rate) AS bill_amount
    FROM booking_commercials bc
    JOIN items i
        ON i.item_id = bc.item_id
    WHERE bc.bill_date >= '2021-10-01'
      AND bc.bill_date < '2021-11-01'
    GROUP BY bc.bill_id
)
SELECT
    obt.bill_id,
    obt.bill_amount
FROM october_bill_totals obt
WHERE obt.bill_amount > 1000
ORDER BY obt.bill_amount DESC, obt.bill_id;


-- Q4: most and least ordered item by month in 2021
WITH monthly_item_qty AS (
    SELECT
        EXTRACT(YEAR FROM bc.bill_date) AS year_no,
        EXTRACT(MONTH FROM bc.bill_date) AS month_no,
        bc.item_id,
        i.item_name,
        SUM(bc.item_quantity) AS total_quantity
    FROM booking_commercials bc
    JOIN items i
        ON i.item_id = bc.item_id
    WHERE bc.bill_date >= '2021-01-01'
      AND bc.bill_date < '2022-01-01'
    GROUP BY
        EXTRACT(YEAR FROM bc.bill_date),
        EXTRACT(MONTH FROM bc.bill_date),
        bc.item_id,
        i.item_name
),
ranked_items AS (
    SELECT
        miq.*,
        DENSE_RANK() OVER (
            PARTITION BY miq.year_no, miq.month_no
            ORDER BY miq.total_quantity DESC, miq.item_id
        ) AS most_rank,
        DENSE_RANK() OVER (
            PARTITION BY miq.year_no, miq.month_no
            ORDER BY miq.total_quantity ASC, miq.item_id
        ) AS least_rank
    FROM monthly_item_qty miq
)
SELECT
    ri.year_no,
    ri.month_no,
    CASE
        WHEN ri.most_rank = 1 THEN 'MOST_ORDERED'
        WHEN ri.least_rank = 1 THEN 'LEAST_ORDERED'
    END AS item_order_type,
    ri.item_id,
    ri.item_name,
    ri.total_quantity
FROM ranked_items ri
WHERE ri.most_rank = 1 OR ri.least_rank = 1
ORDER BY ri.year_no, ri.month_no, item_order_type DESC, ri.item_id;


-- Q5: customers with second highest bill each month in 2021
WITH bill_values AS (
    SELECT
        bc.bill_id,
        MAX(bc.booking_id) AS booking_id,
        MAX(DATE_TRUNC('month', bc.bill_date)) AS bill_month,
        SUM(bc.item_quantity * i.item_rate) AS bill_value
    FROM booking_commercials bc
    JOIN items i
        ON i.item_id = bc.item_id
    WHERE bc.bill_date >= '2021-01-01'
      AND bc.bill_date < '2022-01-01'
    GROUP BY bc.bill_id
),
bill_users AS (
    SELECT
        bv.bill_id,
        bv.bill_month,
        bv.bill_value,
        b.user_id,
        u.name AS customer_name
    FROM bill_values bv
    JOIN bookings b
        ON b.booking_id = bv.booking_id
    JOIN users u
        ON u.user_id = b.user_id
),
ranked_bills AS (
    SELECT
        bu.*,
        DENSE_RANK() OVER (
            PARTITION BY bu.bill_month
            ORDER BY bu.bill_value DESC, bu.bill_id
        ) AS bill_rank
    FROM bill_users bu
)
SELECT
    rb.bill_month,
    rb.user_id,
    rb.customer_name,
    rb.bill_id,
    rb.bill_value
FROM ranked_bills rb
WHERE rb.bill_rank = 2
ORDER BY rb.bill_month, rb.bill_value DESC, rb.user_id;
