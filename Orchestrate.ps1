. ./modules/Write-Log.ps1
. ./modules/Invoke-ApiIngest.ps1
. ./modules/Invoke-Transform.ps1
. ./modules/Invoke-DbLoad.ps1
. ./pipelines/Run-IncrementalLoad.ps1

Write-JsonLog -Level "INFO" -Message "Pipeline starting." -Pipeline "Orchestrator"

# init db
Initialize-WeatherDb

# fetch data from api
$RawData = Fetch-WeatherData -Backfill $true   # switch to $false after first run

# transform
$ParsedData = Parse-ApiResponse -WeatherDataHashTable $RawData

# load (incremental logic lives inside)
Load-IncrementalData -WeatherDataByCity $ParsedData

Write-JsonLog -Level "INFO" -Message "Pipeline complete." -Pipeline "Orchestrator"
