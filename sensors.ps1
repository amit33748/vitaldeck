# Reads the temperature sensors of the board's management controller (BMC) through the IPMI driver
# that ships with Windows. It only reads. Needs administrator rights.
#
# Task Manager starts this when it runs as administrator. To see the readings yourself, run in an
# administrator PowerShell:  powershell -ExecutionPolicy RemoteSigned -File sensors.ps1 -Once
param(
    [int]$Parent = 0,
    [string]$Out = "",
    [switch]$Once,
    [scriptblock]$Transport
)

$ErrorActionPreference = 'Stop'
$script:bmc = $null

# Sends one IPMI request and returns the answer; its first byte is the completion code.
function Send-Ipmi([byte]$netfn, [byte]$command, [byte[]]$data, [byte]$lun = 0) {
    if ($Transport) { return & $Transport $netfn $command $data $lun }
    if (-not $script:bmc) { $script:bmc = Get-CimInstance -Namespace root/wmi -ClassName Microsoft_IPMI }
    $size = [uint32]$data.Length
    if ($size -eq 0) { $data = [byte[]]@(0) }
    $answer = Invoke-CimMethod -InputObject $script:bmc -MethodName RequestResponse -Arguments @{
        NetworkFunction = $netfn; Lun = $lun; ResponderAddress = [byte]$script:bmc.BMCAddress
        Command = $command; RequestDataSize = $size; RequestData = $data
    }
    return , [byte[]]$answer.ResponseData
}

function Get-Signed([int]$value, [int]$bits) {
    if ($value -ge (1 -shl ($bits - 1))) { return $value - (1 -shl $bits) }
    return $value
}

# Reads `count` bytes of one sensor record, a few at a time.
function Read-Record([int]$id, [int]$offset, [int]$count) {
    for ($attempt = 0; $attempt -lt 3; $attempt++) {
        $reserve = Send-Ipmi 0x0A 0x22 ([byte[]]@())
        if ($reserve[0] -ne 0) { throw "The controller refused a reservation (code $($reserve[0]))." }
        $request = [byte[]]@($reserve[1], $reserve[2], ($id -band 0xFF), (($id -shr 8) -band 0xFF), $offset, $count)
        $answer = Send-Ipmi 0x0A 0x23 $request
        if ($answer[0] -eq 0) { return , $answer }
        if ($answer[0] -ne 0xC5) { break }   # 0xC5: reservation lost, try again
    }
    throw "The controller did not return sensor record $id (code $($answer[0]))."
}

# Every full sensor record that measures a temperature.
function Get-TemperatureSensors {
    $id = 0
    for ($n = 0; $n -lt 1000 -and $id -ne 0xFFFF; $n++) {
        $head = Read-Record $id 0 5
        $next = [int]$head[1] + 256 * [int]$head[2]
        $type = $head[6]
        $length = 5 + [int]$head[7]
        if ($type -eq 1) {
            $record = New-Object System.Collections.Generic.List[byte]
            for ($at = 0; $at -lt $length; $at += 16) {
                $part = Read-Record $id $at ([Math]::Min(16, $length - $at))
                for ($i = 3; $i -lt $part.Length; $i++) { $record.Add($part[$i]) }
            }
            # Byte 12 is the sensor type (1 = temperature); 23 is the linearisation (0 = linear).
            if ($record.Count -ge 48 -and $record[12] -eq 1 -and ($record[23] -band 0x7F) -eq 0) {
                $text = $record[47] -band 0x1F
                $name = -join (48..(47 + $text) | Where-Object { $_ -lt $record.Count } | ForEach-Object { [char]$record[$_] })
                [pscustomobject]@{
                    Name   = ($name -replace '[|\r\n\x00]', ' ').Trim()
                    Number = $record[7]
                    Lun    = $record[6] -band 3
                    Format = $record[20] -shr 6
                    M      = Get-Signed ($record[24] + 256 * ($record[25] -shr 6)) 10
                    B      = Get-Signed ($record[26] + 256 * ($record[27] -shr 6)) 10
                    RExp   = Get-Signed ($record[29] -shr 4) 4
                    BExp   = Get-Signed ($record[29] -band 0x0F) 4
                }
            }
        }
        $id = $next
    }
}

# The current value in degrees, or nothing when the sensor has none.
function Read-Temperature($sensor) {
    $answer = Send-Ipmi 0x04 0x2D ([byte[]]@($sensor.Number)) $sensor.Lun
    if ($answer[0] -ne 0) { return }
    # Bit 5: reading unavailable. Bit 6: scanning enabled.
    if (($answer[2] -band 0x20) -or -not ($answer[2] -band 0x40)) { return }
    $raw = [int]$answer[1]
    if ($sensor.Format -eq 2) { $raw = Get-Signed $raw 8 }
    elseif ($sensor.Format -eq 1 -and $raw -ge 128) { $raw = $raw - 255 }
    return ($sensor.M * $raw + $sensor.B * [Math]::Pow(10, $sensor.BExp)) * [Math]::Pow(10, $sensor.RExp)
}

function Write-Lines([string[]]$lines) {
    if ($Once -or -not $Out) { $lines; return }
    [IO.File]::WriteAllText("$Out.new", ($lines -join "`n"))
    Move-Item -LiteralPath "$Out.new" -Destination $Out -Force
}

try {
    Write-Lines @('status|Reading the sensor list from the board controller...')
    $sensors = @(Get-TemperatureSensors)
    while ($true) {
        $lines = foreach ($sensor in $sensors) {
            $value = Read-Temperature $sensor
            if ($null -ne $value) { "temp|$($sensor.Name)|$([int][Math]::Round($value * 10))" }   # tenths of a degree
        }
        if (-not $lines) { $lines = 'status|The board controller reports no temperature readings.' }
        Write-Lines @($lines)
        if ($Once -or -not (Get-Process -Id $Parent -ErrorAction SilentlyContinue)) { break }
        Start-Sleep -Seconds 3
    }
}
catch {
    Write-Lines @("status|Could not read the board controller: $($_.Exception.Message -replace '[|\r\n]', ' ')")
}
