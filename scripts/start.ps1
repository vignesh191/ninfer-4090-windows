<#
  start.ps1 [qwen4|27b] [preset] [-Context N] [-Port 8080] [-ListenAddress 127.0.0.1] [server flags...]

  Serve one model with the flags measured for it on an RTX 4090 that also drives the desktop, in the
  foreground (Ctrl+C stops it). If the card has less free memory than measured - another app holding
  VRAM - the server refuses at startup; this then retries with an eighth less context, up to five
  times, and says so. An explicit -Context is used as given. Every other argument goes to the server
  as is (help\ninfer-serve.txt lists them all). Windows PowerShell 5.1 compatible.

  The arguments are parsed here, not by PowerShell's binder, so that a server flag's value
  (--api-key KEY) can never be taken for a model or a preset.
#>
$cli = @($args)                                  # first: dot-sourcing below resets $args
$ErrorActionPreference = 'Stop'
trap { Write-Host ('ERROR: ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }
. (Join-Path $PSScriptRoot 'models.ps1')

$Model = ''; $Preset = ''; $Context = 0; $Port = 8080; $ListenAddress = '127.0.0.1'; $ServerArgs = @()
$i = 0
if ($i -lt $cli.Count -and "$($cli[$i])" -notlike '-*') { $Model = "$($cli[$i])"; $i++ }
if ($Model -and $i -lt $cli.Count -and "$($cli[$i])" -notlike '-*') { $Preset = "$($cli[$i])"; $i++ }
for (; $i -lt $cli.Count; $i++) {
    $a = "$($cli[$i])"
    if ($a -notin '-Context', '-Port', '-ListenAddress') { $ServerArgs += $a; continue }
    if ($i + 1 -ge $cli.Count) { throw "$a needs a value." }
    $v = "$($cli[++$i])"
    $n = 0
    if ($a -ne '-ListenAddress' -and -not [int]::TryParse($v, [ref] $n)) { throw "$a takes a number, not '$v'." }
    switch ($a) {
        '-Context'       { $Context = $n }
        '-Port'          { $Port = $n }
        '-ListenAddress' { $ListenAddress = $v }
    }
}
if ($Model -and -not $Models.Contains($Model)) { throw ("Unknown model '{0}'. Models: {1}" -f $Model, (@($Models.Keys) -join ', ')) }
if ($Port -lt 1 -or $Port -gt 65535) { throw "Port $Port is out of range (1-65535)." }
if ($Context -lt 0) { throw "Context $Context is negative." }

$Root = Split-Path $PSScriptRoot -Parent
$ModelDir = Join-Path $Root 'models'
$Server = Join-Path $Root 'ninfer-serve.exe'
if (-not (Test-Path $Server)) { throw "ninfer-serve.exe not found in $Root - keep the scripts beside it, as unzipped." }
if (-not (Test-Path (Join-Path $env:SystemRoot 'System32\msvcp140_atomic_wait.dll'))) {
    throw 'The Microsoft Visual C++ Redistributable (x64) is missing or too old. Install it from https://aka.ms/vs/17/release/vc_redist.x64.exe and run this again.'
}

function Test-Installed([string] $key) {
    foreach ($f in $Models[$key].Files) { if (-not (Test-Path (Join-Path $ModelDir $f.File))) { return $false } }
    return $true
}

if (-not $Model) {
    $ready = @($Models.Keys | Where-Object { Test-Installed $_ })
    if ($ready.Count -eq 0) { throw 'No model downloaded yet. Run download.bat first.' }
    if ($ready.Count -eq 1) { $Model = $ready[0] }
    else {
        Write-Host ''
        Write-Host 'Which model?'
        for ($i = 0; $i -lt $ready.Count; $i++) { Write-Host ('  {0} = {1}' -f ($i + 1), $Models[$ready[$i]].Name) }
        $pick = Read-Host ('Choose 1-{0}' -f $ready.Count)
        $n = 0
        if (-not [int]::TryParse($pick, [ref] $n) -or $n -lt 1 -or $n -gt $ready.Count) { throw "No model chosen ('$pick')." }
        $Model = $ready[$n - 1]
    }
}

$spec = $Models[$Model]
if (-not (Test-Installed $Model)) { throw ('{0} is not downloaded. Run:  download.bat {1}' -f $spec.Name, $Model) }
if (-not $Preset) { $Preset = $spec.Default }
if (-not $spec.Presets.Contains($Preset)) {
    throw ("{0} has no preset '{1}'. Presets: {2}" -f $spec.Name, $Preset, (@($spec.Presets.Keys) -join ', '))
}
$set = $spec.Presets[$Preset]
if ($ListenAddress -notin '127.0.0.1', 'localhost' -and $ServerArgs -notcontains '--api-key') {
    Write-Host ('WARNING: listening on {0} with no --api-key opens the API to your whole network.' -f $ListenAddress) -ForegroundColor Yellow
}

$files = @($spec.Files | ForEach-Object { Join-Path $ModelDir $_.File })
$ctx = if ($Context -gt 0) { $Context } else { $set.Context }
$stepDown = ($Context -eq 0)

for ($attempt = 0; $attempt -le 5; $attempt++) {
    $argv = @(& $spec.Args $files $ctx) + $set.Args + @('--model-id', $spec.Id, '--max-concurrency', '1', '--host', $ListenAddress, '--port', $Port) + $ServerArgs
    Write-Host ''
    Write-Host ('{0}  |  {1}: {2}  |  context {3:N0}' -f $spec.Name, $Preset, $set.Note, $ctx) -ForegroundColor Cyan
    Write-Host ('OpenAI-compatible API at http://{0}:{1}/v1, model "{2}"  -  Ctrl+C stops the server.' -f $ListenAddress, $Port, $spec.Id)
    Write-Host ''

    # The server's own console output, streamed live and watched for the one refusal worth retrying.
    $script:short = $false
    $ErrorActionPreference = 'Continue'          # native stderr must not end the script in 5.1
    & $Server @argv 2>&1 | ForEach-Object {
        $line = "$_"
        Write-Host $line
        if ($line -match 'requires \d+ bytes, but only \d+ bytes are available') { $script:short = $true }
    }
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'

    if (-not ($script:short -and $stepDown -and $attempt -lt 5)) { exit $code }
    $ctx = [int]([math]::Floor(($ctx - $ctx / 8) / 4096) * 4096)
    Write-Host ''
    Write-Host ('Not enough free VRAM for that context (another app is using the card). Retrying with {0:N0}.' -f $ctx) -ForegroundColor Yellow
}
