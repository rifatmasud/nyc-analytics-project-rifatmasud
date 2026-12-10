-- Location dimension shared by both data sources
-- Grain: one row per distinct geographically recognized ZIP code

WITH stg_311 AS (

    SELECT *
    FROM {{ ref('stg_nyc_311_dot') }}

),

stg_collisions AS (

    SELECT *
    FROM {{ ref('stg_nyc_motor_vehicle_collisions') }}

),

-- Correct reference ZIP code formatting
reference_cleaned AS (

    SELECT
        CASE
            WHEN TRIM(CAST(zip_code AS STRING)) = '7305'
                THEN '07305'
            ELSE TRIM(CAST(zip_code AS STRING))
        END AS zip_code

    FROM {{ ref('nyc_zip_reference') }}

),

-- Retain unique five-digit reference ZIP codes
valid_zips AS (

    SELECT DISTINCT
        zip_code

    FROM reference_cleaned

    WHERE REGEXP_CONTAINS(zip_code, r'^\d{5}$')

),

-- Combine locations from both staging tables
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

-- Validate ZIP codes against the geographic reference
distinct_zips AS (

    SELECT

        l.zip AS zip_code,

        CASE
            WHEN COUNT(DISTINCT l.borough) = 1
                THEN MAX(l.borough)
            ELSE NULL
        END AS borough

    FROM all_locations AS l

    INNER JOIN valid_zips AS v
        ON l.zip = v.zip_code

    WHERE REGEXP_CONTAINS(l.zip, r'^\d{5}$')

    GROUP BY l.zip

),

-- Generate surrogate keys
zip_dimension AS (

    SELECT

        TO_HEX(MD5(CAST(zip_code AS STRING))) AS zip_key,

        zip_code,
        borough

    FROM distinct_zips

)

SELECT *
FROM zip_dimension