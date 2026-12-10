-- Fact table for NYC DOT 311 service requests.
-- Grain: one row per qualifying service request.
-- Study period: January 2020 through December 2025.

WITH stg_311 AS (

    SELECT *
    FROM {{ ref('stg_nyc_311_dot') }}

),

dates AS (

    SELECT *
    FROM {{ ref('dim_date') }}

),

zips AS (

    SELECT *
    FROM {{ ref('dim_zip') }}

),

request_types AS (

    SELECT *
    FROM {{ ref('dim_request_type') }}

),

request_statuses AS (

    SELECT *
    FROM {{ ref('dim_request_status') }}

),

fact_requests AS (

    SELECT

        -- Fact table primary key
        TO_HEX(
            MD5(CAST(s.request_id AS STRING))
        ) AS request_fact_key,

        -- Original service request identifier
        s.request_id AS unique_key,

        -- Dimension foreign keys
        d.date_key AS created_date_key,

        z.zip_key,

        t.request_type_key,

        rs.request_status_key,

        -- Additive fact measure
        1 AS request_count

    FROM stg_311 AS s

    INNER JOIN dates AS d
        ON DATE(s.created_date) = d.full_date

    INNER JOIN zips AS z
        ON s.zip = z.zip_code

    INNER JOIN request_types AS t
        ON s.complaint_type = t.complaint_type
        AND s.descriptor IS NOT DISTINCT FROM t.descriptor

    INNER JOIN request_statuses AS rs
        ON COALESCE(
            NULLIF(UPPER(TRIM(s.status)), ''),
            'UNKNOWN'
        ) = rs.status

    WHERE s.request_id IS NOT NULL

        AND DATE(s.created_date)
            BETWEEN DATE '2020-01-01'
                AND DATE '2025-12-31'

        AND t.roadway_category IN (
            'Roadway Condition',
            'Traffic Control'
        )

)

SELECT *
FROM fact_requests