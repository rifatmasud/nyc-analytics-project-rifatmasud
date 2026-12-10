-- Request type dimension for DOT 311 service requests.
-- Grain: one row per unique complaint type
-- and descriptor combination.

WITH stg_311 AS (

    SELECT *
    FROM {{ ref('stg_nyc_311_dot') }}

),

distinct_request_types AS (

    SELECT DISTINCT
        complaint_type,
        descriptor

    FROM stg_311

    WHERE complaint_type IS NOT NULL

),

enriched AS (

    SELECT

        complaint_type,
        descriptor,

        CASE

            WHEN UPPER(TRIM(complaint_type)) IN (
                'STREET CONDITION',
                'CURB CONDITION',
                'HIGHWAY CONDITION',
                'BRIDGE CONDITION',
                'TUNNEL CONDITION',
                'DEP STREET CONDITION',
                'DEP HIGHWAY CONDITION',
                'DEP BRIDGE CONDITION'
            )
            THEN 'Roadway Condition'

            WHEN UPPER(TRIM(complaint_type)) IN (
                'STREET LIGHT CONDITION',
                'TRAFFIC SIGNAL CONDITION',
                'STREET SIGN - DAMAGED',
                'STREET SIGN - MISSING',
                'STREET SIGN - DANGLING',
                'HIGHWAY SIGN - DAMAGED',
                'HIGHWAY SIGN - MISSING',
                'HIGHWAY SIGN - DANGLING'
            )
            THEN 'Traffic Control'

            WHEN UPPER(TRIM(complaint_type)) IN (
                'SIDEWALK CONDITION',
                'DEP SIDEWALK CONDITION'
            )
            THEN 'Pedestrian Infrastructure'

            WHEN UPPER(TRIM(complaint_type)) IN (
                'BIKE RACK',
                'BIKE RACK CONDITION'
            )
            THEN 'Cycling Infrastructure'

            ELSE 'Other'

        END AS roadway_category

    FROM distinct_request_types

),

request_type_dimension AS (

    SELECT

        TO_HEX(
            MD5(
                TO_JSON_STRING(
                    STRUCT(complaint_type, descriptor)
                )
            )
        ) AS request_type_key,

        complaint_type,
        descriptor,
        roadway_category

    FROM enriched

)

SELECT *
FROM request_type_dimension