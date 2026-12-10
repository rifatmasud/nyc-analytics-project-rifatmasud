-- Crash time dimension for motor vehicle collisions.
-- Grain: one row per hour of the day.

WITH stg_collisions AS (

    SELECT *
    FROM {{ ref('stg_nyc_motor_vehicle_collisions') }}

),

all_hours AS (

    SELECT DISTINCT
        EXTRACT(HOUR FROM crash_time) AS hour_of_day

    FROM stg_collisions

    WHERE crash_time IS NOT NULL

    UNION DISTINCT

    SELECT hour_of_day

    FROM UNNEST(
        GENERATE_ARRAY(0, 23)
    ) AS hour_of_day

),

time_dimension AS (

    SELECT

        TO_HEX(
            MD5(CAST(hour_of_day AS STRING))
        ) AS crash_time_key,

        hour_of_day,

        CASE
            WHEN hour_of_day BETWEEN 0 AND 5
                THEN 'Overnight'

            WHEN hour_of_day BETWEEN 6 AND 11
                THEN 'Morning'

            WHEN hour_of_day BETWEEN 12 AND 17
                THEN 'Afternoon'

            ELSE 'Evening'

        END AS time_band

    FROM all_hours

)

SELECT *
FROM time_dimension