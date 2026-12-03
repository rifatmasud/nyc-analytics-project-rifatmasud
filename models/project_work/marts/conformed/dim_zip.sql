-- Location dimension shared by both data sources
-- Grain: one row per distinct combination of borough and zip.


WITH stg_311 AS (

    SELECT *
    FROM {{ ref('stg_nyc_311_dot') }}

),

stg_collisions AS (

    SELECT *
    FROM {{ ref('stg_nyc_motor_vehicle_collisions') }}

),

all_locations AS (

    SELECT DISTINCT
        zip,
        borough
    FROM stg_311
    WHERE zip IS NOT NULL

    UNION DISTINCT

    SELECT DISTINCT
        zip,
        borough
    FROM stg_collisions
    WHERE zip IS NOT NULL

),

distinct_zips AS (

    SELECT

        zip AS zip_code,

        CASE
            WHEN COUNT(DISTINCT borough) = 1
            THEN MAX(borough)
            ELSE NULL
        END AS borough

    FROM all_locations

    WHERE REGEXP_CONTAINS(zip, r'^\d{5}$')

    GROUP BY zip

),

zip_dimension AS (

    SELECT

        {{ dbt_utils.generate_surrogate_key([
            'zip_code'
        ]) }} AS zip_key,

        zip_code,
        borough

    FROM distinct_zips

)

SELECT *
FROM zip_dimension