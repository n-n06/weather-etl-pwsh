function Parse-ApiResponse {
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]
        $WeatherDataHashTable
    )
    
    $WeatherDataRowsByCity = @{}

    $WeatherDataHashTable.GetEnumerator().ForEach({
        try {
            $WeatherData = $_.Value | ConvertFrom-Json
            $WeatherDataRows = @()
            for ($i = 0; $i -lt $WeatherData.daily.time.Count; $i++) {
                $WeatherDataObject = [PSCustomObject]@{
                    City             = $_.Key
                    Date             = $WeatherData.daily.time[$i]
                    TemperatureMax   = $WeatherData.daily.temperature_2m_max[$i]
                    TemperatureMin   = $WeatherData.daily.temperature_2m_min[$i]
                    PrecipitationSum = $WeatherData.daily.precipitation_sum[$i]
                    WindMax          = $WeatherData.daily.wind_speed_10m_max[$i]
                }
                $WeatherDataRows += $WeatherDataObject
            }
            $WeatherDataRowsByCity.Add($_.Key, $WeatherDataRows)
        }
        catch {
            Write-JsonLog -Level "ERROR" -Message "Failed to transform data for $($_.Key): $($_.Exception.Message)" -Pipeline "Transform"
        }
    })

    return $WeatherDataRowsByCity

}
