param(
    [Parameter(Mandatory = $true)][string]$Port,
    [string]$File,
    [int]$Baud = 115200
)

$ErrorActionPreference = 'Stop'

if (-not $File) { $File = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'input.txt' }

$text = Get-Content $File -Raw
$in = @([regex]::Matches($text, '\d+') | ForEach-Object { [int]$_.Value })
if ($in.Count -ne 200) { throw "$File must contain 200 numbers (A then B), found $($in.Count)" }
if (($in | Measure-Object -Maximum).Maximum -gt 255) { throw "values must be 0..255" }

$n = 10
$ref = New-Object 'int[]' ($n * $n)
for ($i = 0; $i -lt $n; $i++) {
    for ($j = 0; $j -lt $n; $j++) {
        $s = $in[100 + $i * $n + $j]
        for ($k = 0; $k -lt $n; $k++) { $s += $in[$i * $n + $k] * $in[$k * $n + $j] }
        $ref[$i * $n + $j] = $s
    }
}

$sp = New-Object System.IO.Ports.SerialPort $Port, $Baud, 'None', 8, 'One'
$sp.NewLine = "`r`n"
$sp.ReadTimeout = 5000
$sp.Open()
$sp.DiscardInBuffer()

Write-Host "-> $File ($Port, $Baud)"
$sp.Write($text.TrimEnd() + "`r`n")

$out = @()
try {
    do {
        $line = $sp.ReadLine()
        Write-Host $line
        if ($line -match '^[\d ]+$') { $out += @([regex]::Matches($line, '\d+') | ForEach-Object { [int]$_.Value }) }
    } until ($line -eq 'END')
}
finally {
    $sp.Close()
}

$errors = 0
for ($k = 0; $k -lt $n * $n; $k++) { if ($out[$k] -ne $ref[$k]) { $errors++ } }
Write-Host "CHECK: $($out.Count) elements, $errors errors"
