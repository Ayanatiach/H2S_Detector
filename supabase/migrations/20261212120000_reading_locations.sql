-- H2S Detector v1.1: where each reading was taken, so the map can show
-- exposure hotspots to the team.
--
-- All columns are nullable: readings made before this migration, readings
-- from older app versions, and scans taken without a GPS fix have no
-- location. Row-level security is unchanged: the table-level grants and the
-- insert/select policies already cover new columns (a worker can still only
-- insert rows as themselves, and read others' rows from the last 12 hours).

alter table public.dosimeter_logs
  add column if not exists latitude double precision,
  add column if not exists longitude double precision,
  add column if not exists accuracy_m real;

alter table public.dosimeter_logs
  drop constraint if exists dosimeter_logs_latitude_range,
  drop constraint if exists dosimeter_logs_longitude_range,
  drop constraint if exists dosimeter_logs_accuracy_nonneg,
  drop constraint if exists dosimeter_logs_location_pair;

alter table public.dosimeter_logs
  add constraint dosimeter_logs_latitude_range
    check (latitude between -90 and 90),
  add constraint dosimeter_logs_longitude_range
    check (longitude between -180 and 180),
  add constraint dosimeter_logs_accuracy_nonneg
    check (accuracy_m >= 0),
  -- A position is both coordinates or neither.
  add constraint dosimeter_logs_location_pair
    check ((latitude is null) = (longitude is null));
