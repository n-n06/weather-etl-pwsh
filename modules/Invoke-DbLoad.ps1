Import-Module PSSQLite


$ScriptsLocation = "$(Get-Location)/sql/"
$DbLocation = "$(Get-Location)/weather.db"


function Initialize-WeatherDb {
    # create tables if not exists
    $InitSqlLocation = Join-Path -Path $ScriptsLocation -ChildPath "init.sql"
    $InitSqlScript = Get-Content -Raw $InitSqlLocation

    Invoke-SqliteQuery -DataSource $DbLocation -Query $InitSqlScript
    Write-JsonLog -Level "INFO" -Message "Creating Database tables if absent." 
}


function Invoke-CityLoadTransaction {
    param (
        [Parameter(Mandatory = $true)]
        [string]$City,

        [Parameter(Mandatory=$true)]
        [PSCustomObject[]]
        $RowsToLoad,

        [Parameter(Mandatory = $true)]
        [string]$MaxDate
    )

    $UpsertQuery = Get-Content -Raw (Join-Path $ScriptsLocation "upsert.sql")
    $WatermarkQuery = Get-Content -Raw (Join-Path $ScriptsLocation "watermark.sql")

    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $Connection = New-SQLiteConnection -DataSource $DbLocation
    $Transaction = $null

    try {
        $Transaction = $Connection.BeginTransaction()

        foreach ($Row in $RowsToLoad) {
            Invoke-SqliteQuery -SQLiteConnection $Connection -Query $UpsertQuery `
                -SqlParameters @{
                    city = $Row.City
                    date = $Row.Date
                    tempMax = $Row.TemperatureMax    
                    tempMin = $Row.TemperatureMin
                    precip = $Row.PrecipitationSum
                    windMax = $Row.WindMax
                    loadedAt = $Timestamp
                }
        }
 
        Invoke-SqliteQuery -SQLiteConnection $Connection -Query $WatermarkQuery `
            -SqlParameters @{
                city = $City
                last_loaded = $MaxDate
            }

        $Transaction.Commit()
    }
    catch {
        if ($null -ne $Transaction) { $Transaction.Rollback() }
        throw   
    }
    finally {
        $Connection.Close()
    }
}
