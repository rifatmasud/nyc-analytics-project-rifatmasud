-- Request status dimension for DOT 311 service requests.
-- Grain: one row per standardized request status.

WITH stg_311 AS (

    SELECT *
    FROM {{ ref('stg_nyc_311_dot') }}

),

distinct_statuses AS (

    SELECT DISTINCT

        COALESCE(
            NULLIF(UPPER(TRIM(status)), ''),
            'UNKNOWN'
        ) AS status

    FROM stg_311

),

status_dimension AS (

    SELECT

        TO_HEX(
            MD5(CAST(status AS STRING))
        ) AS request_status_key,

        status

    FROM distinct_statuses

)

SELECT *
FROM status_dimension