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

            WHEN REGEXP_CONTAINS(
                LOWER(CONCAT(
                    complaint_type, ' ',
                    COALESCE(descriptor, '')
                )),
                r'traffic signal|traffic light|street sign|traffic sign|traffic control|street light|streetlight'
            )
            THEN 'Traffic Control'

            WHEN REGEXP_CONTAINS(
                LOWER(CONCAT(
                    complaint_type, ' ',
                    COALESCE(descriptor, '')
                )),
                r'sidewalk|pedestrian|crosswalk'
            )
            THEN 'Pedestrian Infrastructure'

            WHEN REGEXP_CONTAINS(
                LOWER(CONCAT(
                    complaint_type, ' ',
                    COALESCE(descriptor, '')
                )),
                r'bike|bicycle|cycling'
            )
            THEN 'Cycling Infrastructure'

            WHEN REGEXP_CONTAINS(
                LOWER(CONCAT(
                    complaint_type, ' ',
                    COALESCE(descriptor, '')
                )),
                r'pothole|street condition|roadway|road condition|highway|broken curb'
            )
            THEN 'Roadway Condition'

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