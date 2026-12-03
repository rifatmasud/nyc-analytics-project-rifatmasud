-- Clean and standardize NYC motor vehicle collisions.
-- One row per unique collision.

WITH source AS (

    SELECT *
    FROM {{ source('raw', 'source_motor_vehicle_collisions') }}

),

cleaned AS (

    SELECT
        SAFE_CAST(collision_id AS INT64) AS collision_id,

        SAFE_CAST(crash_date AS DATE) AS crash_date,

        SAFE_CAST(crash_time AS TIME) AS crash_time,

        CASE
            WHEN REGEXP_CONTAINS(
                TRIM(CAST(zip_code AS STRING)),
                r'^\d{5}(-?\d{4})?$'
            )
            THEN SUBSTR(TRIM(CAST(zip_code AS STRING)), 1, 5)
            ELSE NULL
        END AS zip,

        NULLIF(
            INITCAP(TRIM(CAST(borough AS STRING))), ''
        ) AS borough,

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