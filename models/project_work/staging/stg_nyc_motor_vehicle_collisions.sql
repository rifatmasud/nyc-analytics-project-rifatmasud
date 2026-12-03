-- Clean and standardize NYC motor vehicle collisions.
-- Grain: one row per unique reported collision.

WITH source AS (

    SELECT *
    FROM {{ source('raw', 'source_motor_vehicle_collisions') }}

),

cleaned AS (

    SELECT

        -- Collision identifier
        SAFE_CAST(collision_id AS INT64) AS collision_id,

        -- Date and time
        COALESCE(
            SAFE_CAST(crash_date AS DATE),
            DATE(SAFE_CAST(crash_date AS DATETIME))
        ) AS crash_date,

        SAFE_CAST(crash_time AS TIME) AS crash_time,

        -- Normalize ZIP codes using the same 311 rules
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
            WHEN UPPER(TRIM(borough))
                IN ('MANHATTAN', 'NEW YORK COUNTY')
                THEN 'Manhattan'

            WHEN UPPER(TRIM(borough))
                IN ('BRONX', 'THE BRONX')
                THEN 'Bronx'

            WHEN UPPER(TRIM(borough))
                IN ('BROOKLYN', 'KINGS COUNTY')
                THEN 'Brooklyn'

            WHEN UPPER(TRIM(borough))
                IN ('QUEENS', 'QUEEN', 'QUEENS COUNTY')
                THEN 'Queens'

            WHEN UPPER(TRIM(borough))
                IN ('STATEN ISLAND', 'RICHMOND COUNTY')
                THEN 'Staten Island'

            ELSE NULL
        END AS borough,

        -- Collision severity information
        SAFE_CAST(
            number_of_persons_injured AS INT64
        ) AS persons_injured,

        SAFE_CAST(
            number_of_persons_killed AS INT64
        ) AS persons_killed

    FROM source

),

filtered AS (

    SELECT

        *,

        -- Whether the collision involved an injury
        CASE
            WHEN persons_injured > 0 THEN 1
            WHEN persons_injured = 0 THEN 0
            ELSE NULL
        END AS injury_involved_count,

        -- Whether the collision involved a fatality
        CASE
            WHEN persons_killed > 0 THEN 1
            WHEN persons_killed = 0 THEN 0
            ELSE NULL
        END AS fatality_involved_count,

        CURRENT_TIMESTAMP() AS _stg_loaded_at

    FROM cleaned

    WHERE collision_id IS NOT NULL
      AND crash_date
          BETWEEN DATE '2020-01-01' AND DATE '2025-12-31'

),

deduplicated AS (

    SELECT *

    FROM filtered

    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY collision_id
        ORDER BY crash_date DESC, crash_time DESC
    ) = 1

)

SELECT *
FROM deduplicated