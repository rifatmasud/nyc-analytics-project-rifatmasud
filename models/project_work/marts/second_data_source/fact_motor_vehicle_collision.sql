-- Fact table for NYC motor vehicle collisions.
-- Grain: one row per qualifying motor vehicle collision.
-- Study period: January 2020 through December 2025.

WITH stg_collisions AS (

    SELECT *
    FROM {{ ref('stg_nyc_motor_vehicle_collisions') }}

),

dates AS (

    SELECT *
    FROM {{ ref('dim_date') }}

),

zips AS (

    SELECT *
    FROM {{ ref('dim_zip') }}

),

crash_times AS (

    SELECT *
    FROM {{ ref('dim_crash_time') }}

),

cleaned_collisions AS (

    SELECT

        * EXCEPT (
            persons_injured,
            persons_killed
        ),

        CASE
            WHEN persons_injured >= 0
                THEN persons_injured
            ELSE NULL
        END AS persons_injured,

        CASE
            WHEN persons_killed >= 0
                THEN persons_killed
            ELSE NULL
        END AS persons_killed

    FROM stg_collisions

),

fact_collisions AS (

    SELECT

        -- Fact table primary key
        TO_HEX(
            MD5(CAST(c.collision_id AS STRING))
        ) AS collision_fact_key,

        -- Original collision identifier
        c.collision_id,

        -- Dimension foreign keys
        d.date_key AS crash_date_key,

        z.zip_key,

        ct.crash_time_key,

        -- Additive fact measures
        1 AS collision_count,

        c.persons_injured,

        c.persons_killed,

        -- Injury involvement indicator
        CASE
            WHEN c.persons_injured > 0 THEN 1
            WHEN c.persons_injured = 0 THEN 0
            ELSE NULL
        END AS injury_involved_count,

        -- Fatality involvement indicator
        CASE
            WHEN c.persons_killed > 0 THEN 1
            WHEN c.persons_killed = 0 THEN 0
            ELSE NULL
        END AS fatality_involved_count

    FROM cleaned_collisions AS c

    INNER JOIN dates AS d
        ON c.crash_date = d.full_date

    INNER JOIN zips AS z
        ON c.zip = z.zip_code

    LEFT JOIN crash_times AS ct
        ON EXTRACT(HOUR FROM c.crash_time)
            = ct.hour_of_day

    WHERE c.collision_id IS NOT NULL

        AND c.crash_date
            BETWEEN DATE '2020-01-01'
                AND DATE '2025-12-31'

)

SELECT *
FROM fact_collisions