Import-Module PSSQLite

$DbLocation = "$(Get-Location)/weather.db"


function Load-OneCityData {
    param (
        [Parameter(Mandatory = $true)]
        [string]
        $City,

        [Parameter(Mandatory = $true)]
        [PSCustomObject[]]
        $DataRows
    )

    # Watermark logic
    $WatermarkQuery = "SELECT * FROM pipeline_watermark WHERE city=@city"
    $WatermarkResult = Invoke-SqliteQuery -DataSource $DbLocation -Query $WatermarkQuery -SqlParameters @{
        city = $City
    }
    

    if ($WatermarkResult -and $WatermarkResult.last_loaded) {
        # Idempotent Load
        $LastLoaded = [datetime]$WatermarkResult.last_loaded
        $RowsToLoad = $DataRows | Where-Object { [datetime]$_.Date -gt $LastLoaded }
        Write-JsonLog -Level "INFO" -Message "$City - watermark found ($($LastLoaded.ToString('yyyy-MM-dd'))). $($RowsToLoad.Count) new rows to load." -Pipeline "Load"
    } else {
        # No watermark - Backfill
        $RowsToLoad = $DataRows
        Write-JsonLog -Level "INFO" -Message "$City - no watermark found. Loading all $($RowsToLoad.Count) rows (backfill)." -Pipeline "Load"
    }

    if ($RowsToLoad.Count -eq 0) {
        Write-JsonLog -Level "INFO" -Message "$City - already up to date. Skipping." -Pipeline "Load"
        return
    }

    $MaxDate = ($RowsToLoad | Sort-Object Date -Descending | Select-Object -First 1).Date

    Invoke-CityLoadTransaction -City $City -RowsToLoad $RowsToLoad -MaxDate $MaxDate


    Write-JsonLog -Level "INFO" -Message "$City - loaded $($RowsToLoad.Count) rows. Watermark updated to $MaxDate." -Pipeline "Load"
    
}


function Load-IncrementalData {
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$WeatherDataByCity
    )

    $WeatherDataByCity.GetEnumerator().ForEach({
        try {
            Load-OneCityData -City $_.Key -DataRows $_.Value
        } catch {
            Write-JsonLog -Level "ERROR" -Message "Failed to load data for $($_.Key): $($_.Exception.Message)" -Pipeline "Load"
        }
    })
}
