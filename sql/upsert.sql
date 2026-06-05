INSERT OR REPLACE INTO weather_daily (city, date, temp_max, temp_min, precipitation, wind_max, loaded_at)
VALUES (@city, @date, @tempMax, @tempMin, @precip, @windMax, @loadedAt);
