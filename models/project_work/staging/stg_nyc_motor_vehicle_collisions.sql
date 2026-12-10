-- Clean and standardize NYC motor vehicle collisions.
-- Grain: one row per unique collision.

WITH source AS (

    SELECT *
    FROM {{ source('raw', 'source_motor_vehicle_collisions') }}

),

cleaned AS (

    SELECT

        -- Preserve collision identifiers as strings
        NULLIF(TRIM(CAST(collision_id AS STRING)), '')
            AS collision_id,

        -- Standardize date and time
        SAFE_CAST(crash_date AS DATE) AS crash_date,
        COALESCE(
        SAFE.PARSE_TIME('%H:%M', TRIM(crash_time)),
          SAFE_CAST(TRIM(crash_time) AS TIME)
        ) AS crash_time,
        

        -- Normalize ZIP codes
        CASE
            WHEN REGEXP_CONTAINS(
                TRIM(CAST(zip_code AS STRING)),
                r'^\d{5}(-?\d{4})?$'
            )
            THEN SUBSTR(
                TRIM(CAST(zip_code AS STRING)), 1, 5
            )
            ELSE NULL
        END AS zip,

        -- Standardize borough names
        CASE
            WHEN UPPER(TRIM(borough)) = 'MANHATTAN'
                THEN 'Manhattan'
            WHEN UPPER(TRIM(borough)) = 'BROOKLYN'
                THEN 'Brooklyn'
            WHEN UPPER(TRIM(borough)) = 'QUEENS'
                THEN 'Queens'
            WHEN UPPER(TRIM(borough)) = 'BRONX'
                THEN 'Bronx'
            WHEN UPPER(TRIM(borough)) = 'STATEN ISLAND'
                THEN 'Staten Island'
            ELSE NULL
        END AS borough,

        SAFE_CAST(number_of_persons_injured AS INT64)
            AS persons_injured,

        SAFE_CAST(number_of_persons_killed AS INT64)
            AS persons_killed

    FROM source

)

SELECT
    *,

    CASE
        WHEN persons_injured > 0 THEN 1
        WHEN persons_injured = 0 THEN 0
        ELSE NULL
    END AS injury_involved_count,

    CASE
        WHEN persons_killed > 0 THEN 1
        WHEN persons_killed = 0 THEN 0
        ELSE NULL
    END AS fatality_involved_count,

    CURRENT_TIMESTAMP() AS _stg_loaded_at

FROM cleaned

WHERE collision_id IS NOT NULL

    AND crash_date BETWEEN DATE '2020-01-01'
                       AND DATE '2025-12-31'

QUALIFY ROW_NUMBER() OVER (
    PARTITION BY collision_id
    ORDER BY crash_date DESC, crash_time DESC
) = 1