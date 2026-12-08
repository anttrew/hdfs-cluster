SET search_path TO team36, public;

DROP EXTERNAL TABLE IF EXISTS team36_ext;
DROP TABLE IF EXISTS team36_daily;
DROP TABLE IF EXISTS team36_taxi;

CREATE EXTERNAL TABLE team36_ext (
    pickup_day       date,
    pickup_zone_id   integer,
    passenger_count  numeric,
    trip_distance    numeric,
    amount_cents     integer,
    vendor_id        integer,
    pickup_at        timestamp,
    dropoff_at       timestamp
)
LOCATION ('gpfdist://team-05-en:8081/team36/team36_taxi.csv')
FORMAT 'CSV' (HEADER DELIMITER ',');

SELECT count(*) AS external_rows
FROM team36_ext;

CREATE TABLE team36_taxi (
    pickup_day       date,
    pickup_zone_id   integer,
    passenger_count  numeric,
    trip_distance    numeric,
    amount_cents     integer,
    vendor_id        integer,
    pickup_at        timestamp,
    dropoff_at       timestamp
)
DISTRIBUTED BY (pickup_zone_id);

INSERT INTO team36_taxi
SELECT *
FROM team36_ext;

SELECT count(*) AS internal_rows
FROM team36_taxi;

SELECT
    gp_segment_id,
    count(*) AS rows
FROM team36_taxi
GROUP BY gp_segment_id
ORDER BY gp_segment_id;

SELECT
    pickup_day,
    count(*) AS trips,
    round(sum(amount_cents) / 100.0, 2) AS revenue,
    round(avg(trip_distance), 2) AS avg_distance
FROM team36_taxi
GROUP BY pickup_day
ORDER BY pickup_day
LIMIT 10;

SELECT
    z.borough,
    count(*) AS trips,
    round(sum(t.amount_cents) / 100.0, 2) AS revenue,
    round(avg(t.trip_distance), 2) AS avg_distance
FROM team36_taxi t
JOIN public.taxi_zones z
    ON t.pickup_zone_id = z.location_id
GROUP BY z.borough
ORDER BY trips DESC;

CREATE TABLE team36_daily AS
SELECT
    pickup_day,
    count(*) AS trip_count,
    round(sum(amount_cents) / 100.0, 2) AS revenue,
    round(avg(trip_distance), 2) AS avg_distance
FROM team36_taxi
GROUP BY pickup_day
DISTRIBUTED BY (pickup_day);

ANALYZE team36_taxi;
ANALYZE team36_daily;

SELECT *
FROM team36_daily
ORDER BY pickup_day
LIMIT 10;

DROP EXTERNAL TABLE team36_ext;
