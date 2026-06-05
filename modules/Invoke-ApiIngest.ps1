function Fetch-WeatherData {
    #
    param (
        [Parameter(Mandatory=$true)]
        [Bool]
        $Backfill
    )
    # Pulls weather data for 4 cities and returns and array of json objects
    $WeatherData = @{}
  
    $ConfigLocation = "$(Get-Location)/config/pipeline_config.json"
    $ConfigObject = Get-Content -Raw $ConfigLocation | ConvertFrom-Json

    $Cities = $ConfigObject.cities
    
    if ($Backfill -eq $true) {
        $HistoryDays = $ConfigObject.history_days
    } else {
        $HistoryDays = 0
    }

    $Variables = $ConfigObject.variables | Join-String -Separator ","
    $RetryAttempts = $ConfigObject.retry_attempts
    $RetryDelaySeconds = $ConfigObject.retry_delay_seconds

    $Cities.ForEach({
        $RequestAttempts = 0
        $Uri = "https://api.open-meteo.com/v1/forecast?latitude=$($_.lat)&longitude=$($_.lon)&daily=$($Variables)&past_days=$($HistoryDays)"

        
        while ($RequestAttempts -lt $RetryAttempts) {
            try {
                $Response = Invoke-WebRequest -Uri $Uri -Method Get
                # this will only execute if the Invoke-WebRequest is successful
                $StatusCode = $Response.StatusCode
                $WeatherData.Add($_.name, $Response)

                break
            } catch {
                $StatusCode = $_.Exception.Response.StatusCode.value__
                $RequestAttempts += 1
                $Timeout = $RequestAttempts * $RetryDelaySeconds
                Write-JsonLog -Level "WARN" -Message "Attempt $RequestAttempts failed for $($_.name). Status: $StatusCode. Retrying in ${Timeout}s." -Pipeline "Ingest"
                Start-Sleep -Seconds $Timeout
            }
        }

        if ($RequestAttempts -ge $RetryAttempts -and -not $WeatherData.ContainsKey($_.name)) {
            Write-JsonLog -Level "ERROR" -Message "All $RetryAttempts attempts failed for $($_.name). Skipping." -Pipeline "Ingest"
        }
    }) 
    return $WeatherData
}

