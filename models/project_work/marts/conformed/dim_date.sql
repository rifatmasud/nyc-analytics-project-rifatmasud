-- Date dimension shared by DOT 311 service requests and DOB NOW job filings

-- Build initial CTEs for Jinja syntax to make refs to staging models easier
-- TODO: Replace ref with your staging model name 
WITH stg_311 AS (

    SELECT *
    FROM {{ ref('stg_nyc_311_dot') }}

),

stg_collisions AS (

    SELECT *
    FROM {{ ref('stg_nyc_motor_vehicle_collisions') }}

),

all_dates AS (

    SELECT DISTINCT
        DATE(created_date) AS full_date
    FROM stg_311
    WHERE created_date IS NOT NULL

    UNION DISTINCT

    SELECT DISTINCT
        crash_date AS full_date
    FROM stg_collisions
    WHERE crash_date IS NOT NULL

    UNION DISTINCT

    SELECT full_date
    FROM UNNEST(
        GENERATE_DATE_ARRAY(
            DATE '2020-01-01',
            DATE '2025-12-31'
        )
    ) AS full_date

),

date_dimension AS (

    SELECT

      TO_HEX(MD5(CAST(full_date AS STRING))) AS date_key,

        full_date,

        EXTRACT(YEAR FROM full_date)
            AS calendar_year,

        EXTRACT(QUARTER FROM full_date)
            AS calendar_quarter,

        EXTRACT(MONTH FROM full_date)
            AS calendar_month,

        DATE_TRUNC(full_date, MONTH)
            AS month_start_date,

        FORMAT_DATE('%B', full_date)
            AS month_name

    FROM all_dates

    WHERE full_date BETWEEN DATE '2020-01-01'
                        AND DATE '2025-12-31'

)

SELECT *
FROM date_dimension