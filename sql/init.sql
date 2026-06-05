CREATE TABLE IF NOT EXISTS weather_daily (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    city          TEXT NOT NULL,
    date          TEXT NOT NULL,
    temp_max      REAL,
    temp_min      REAL,
    precipitation REAL,
    wind_max      REAL,
    loaded_at     TEXT,
    UNIQUE(city, date)
);

CREATE TABLE IF NOT EXISTS pipeline_watermark (
    city          TEXT PRIMARY KEY,
    last_loaded   TEXT
);
