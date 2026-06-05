function Write-JsonLog {
    [alias("wjl")]
    param (
        # Log level
        [ValidateSet("INFO", "WARN", "ERROR", IgnoreCase=$false)]
        [string]$Level = "INFO",

        # Log message
        [Parameter(Mandatory = $true)]
        [string]$Message,

        # Directory to log the files into
        [string]$logDirectory = "$(Get-Location)/logs",

        # OPTIONAL: pipeline parameter - to be used in other scripts
        [Parameter(Mandatory = $false)]
        [string]$Pipeline
    )
    
    # timestamp and date
    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $Date = Get-Date -Format "yyyy-MM-dd"
    
    # calling function for logging
    $CallStackDepth = 0
    $fullCallStack = Get-PSCallStack
    $CallingFunction = $fullCallStack[1].FunctionName


    # object that will be serialized into json
    $LogObject = [PSCustomObject]@{
        Timestamp       = $Timestamp
        Level           = $Level
        Pipeline        = $Pipeline
        Message         = $Message
        CallingFunction = $CallingFunction
    }

    # exception handling
    if ($Level -eq "ERROR") {

        if ($LastException.ErrorRecord) {
            $LastError = $LastException.ErrorRecord
        } else {
            $LastError = $LastException
        }

        if ($LastException.InvocationInfo.MyCommand.Version) {
            $version = $LastError.InvocationInfo.MyCommand.Version.ToString()
        }
        $LastErrorObject = @{
            "ExceptionMessage"    = $LastError.Exception.Message
            "ExceptionSource"     = $LastError.Exception.Source
            "ExceptionStackTrace" = $LastError.Exception.StackTrace
            "PositionMessage"     = $LastError.InvocationInfo.PositionMessage
            "InvocationName"      = $LastError.InvocationInfo.InvocationName
            "MyCommandVersion"    = $version
            "ScriptName"          = $LastError.InvocationInfo.ScriptName
        }

        $LogObject | Add-Member -MemberType NoteProperty -Name LastError -Value $LastErrorObject
      
        # logging the entire call stack
        $FullCallStackWithoutLogFunction = $fullCallStack | ForEach-Object {
            if ($CallStackDepth -gt 0) {
                [PSCustomObject]@{
                    CallStackDepth   = $CallStackDepth
                    ScriptLineNumber = $_.ScriptLineNumber
                    FunctionName     = $_.FunctionName
                    ScriptName       = $_.ScriptName
                    Location         = $_.Location
                    Command          = $_.Command
                    Arguments        = $_.Arguments
                }
            }
            $CallStackDepth++
        }
    
        $LogObject | Add-Member -MemberType NoteProperty -Name fullCallStackDump -Value $FullCallStackWithoutLogFunction
            
        $WriteHostColor = @{ForegroundColor = "DarkRed"}

    } elseif ($Level -eq "WARN"){

        $WriteHostColor = @{ForegroundColor = "Yellow"}

    } else {
        
        $WriteHostColor = @{ForegroundColor = "White"}

    }
    
    
    # structured logging  into json files
    $logFilePath = Join-Path "$logDirectory" "log_$($Date).json"
    $logFilePath = $logFilePath.Replace(" ", "_")

    $LogObject | ConvertTo-Json  -Depth 2 | % {$_ + ","} | Out-File -FilePath $logFilePath -Append -Encoding utf8
    
    # logging to console as well
    Write-Host "[$($LogObject.Timestamp)] | [$($LogObject.Level)] | $($LogObject.CallingFunction) | $($LogObject.Message)" @WriteHostColor
}


