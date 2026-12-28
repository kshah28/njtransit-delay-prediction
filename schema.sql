-- NJ Transit delay project: SQLite schema (CS 210)
DROP TABLE IF EXISTS stops;
DROP TABLE IF EXISTS trains;
DROP TABLE IF EXISTS lines;
DROP TABLE IF EXISTS stations;
DROP TABLE IF EXISTS weather;

CREATE TABLE stations (
    station_id INTEGER PRIMARY KEY,
    name       TEXT NOT NULL
);

CREATE TABLE lines (
    line_id INTEGER PRIMARY KEY,
    name    TEXT NOT NULL UNIQUE
);

-- one row per train per service date (the same train number runs every day)
CREATE TABLE trains (
    trip_id      INTEGER PRIMARY KEY,
    train_id     TEXT NOT NULL,
    service_date TEXT NOT NULL,
    line_id      INTEGER NOT NULL,
    UNIQUE (train_id, service_date),
    FOREIGN KEY (line_id) REFERENCES lines(line_id)
);

CREATE TABLE stops (
    stop_id       INTEGER PRIMARY KEY,
    trip_id       INTEGER NOT NULL,
    station_id    INTEGER NOT NULL,
    stop_sequence INTEGER NOT NULL CHECK (stop_sequence >= 1),
    sched_time    TEXT NOT NULL,
    actual_time   TEXT,
    delay_min     REAL CHECK (delay_min IS NULL OR delay_min > -180),
    status        TEXT NOT NULL,
    FOREIGN KEY (trip_id)    REFERENCES trains(trip_id),
    FOREIGN KEY (station_id) REFERENCES stations(station_id)
);

CREATE TABLE weather (
    obs_time TEXT PRIMARY KEY,   -- hourly, 'YYYY-MM-DD HH:00:00'
    temp     REAL,
    precip   REAL CHECK (precip IS NULL OR precip >= 0),
    snow     REAL CHECK (snow IS NULL OR snow >= 0),
    wind     REAL CHECK (wind IS NULL OR wind >= 0)
);

CREATE INDEX idx_stops_sched   ON stops(sched_time);
CREATE INDEX idx_stops_station ON stops(station_id);
