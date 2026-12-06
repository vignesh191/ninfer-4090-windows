<#
  download.ps1 [qwen4|27b] - download one model's pinned files into models\, resumably, and verify them.

  Each file is fetched at an exact Hugging Face revision to <name>.part, checked against its published
  SHA-256, and only then renamed to its final name, so a file in models\ is always a verified one.
  An interrupted download resumes where it stopped. Windows PowerShell 5.1 compatible.
#>
param([string] $Model = '')

$ErrorActionPreference = 'Stop'
trap { Write-Host ('ERROR: ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }
. (Join-Path $PSScriptRoot 'models.ps1')
if ($Model -and -not $Models.Contains($Model)) { throw ("Unknown model '{0}'. Models: {1}" -f $Model, (@($Models.Keys) -join ', ')) }
$ModelDir = Join-Path (Split-Path $PSScriptRoot -Parent) 'models'

function Format-Gib([double] $bytes) { '{0:N1} GiB' -f ($bytes / 1GB) }

# SHA-256 through .NET itself: no module to load, so it works from any shell that started this.
function Get-Sha256([string] $path) {
    $sha = [Security.Cryptography.SHA256]::Create()
    $stream = New-Object IO.FileStream($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read, 1MB)
    try { -join ($sha.ComputeHash($stream) | ForEach-Object { $_.ToString('x2') }) }
    finally { $stream.Dispose(); $sha.Dispose() }
}

if (-not $Model) {
    Write-Host ''
    Write-Host 'Which model do you want to download?'
    $keys = @($Models.Keys)
    for ($i = 0; $i -lt $keys.Count; $i++) {
        $m = $Models[$keys[$i]]
        $size = 0; foreach ($f in $m.Files) { $size += $f.Size }
        Write-Host ('  {0} = {1,-15} {2,9}   {3}' -f ($i + 1), $m.Name, (Format-Gib $size), $m.Summary)
    }
    $pick = Read-Host ('Choose 1-{0}' -f $keys.Count)
    $n = 0
    if (-not [int]::TryParse($pick, [ref] $n) -or $n -lt 1 -or $n -gt $keys.Count) { throw "No model chosen ('$pick')." }
    $Model = $keys[$n - 1]
}

$spec = $Models[$Model]
$curl = Join-Path $env:SystemRoot 'System32\curl.exe'
if (-not (Test-Path $curl)) { throw "curl.exe not found at $curl (it ships with Windows 10 1803 and later)." }
New-Item -ItemType Directory -Force -Path $ModelDir | Out-Null

# Room for whatever is still missing, plus 2 GiB to spare.
$missing = 0
foreach ($f in $spec.Files) {
    $final = Join-Path $ModelDir $f.File
    $part = $final + '.part'
    if (Test-Path $final) { continue }
    $have = 0
    if (Test-Path $part) { $have = (Get-Item $part).Length }
    $missing += $f.Size - $have
}
$drive = Get-PSDrive -Name (Split-Path $ModelDir -Qualifier).TrimEnd(':')
if ($missing -gt 0 -and $drive.Free -lt $missing + 2GB) {
    throw ('{0} needs {1} more; {2}: has {3} free.' -f $spec.Name, (Format-Gib $missing), $drive.Name, (Format-Gib $drive.Free))
}

foreach ($f in $spec.Files) {
    $final = Join-Path $ModelDir $f.File
    $part = $final + '.part'
    Write-Host ''
    if (Test-Path $final) {
        if ((Get-Item $final).Length -eq $f.Size) { Write-Host ('{0}: already here.' -f $f.File) -ForegroundColor Green; continue }
        Write-Host ('{0}: wrong size, downloading it again.' -f $f.File) -ForegroundColor Yellow
        Remove-Item $final -Force
    }
    $url = 'https://huggingface.co/{0}/resolve/{1}/{2}' -f $f.Repo, $f.Rev, $f.File
    Write-Host ('{0}  ({1})' -f $f.File, (Format-Gib $f.Size)) -ForegroundColor Cyan
    $have = 0
    if (Test-Path $part) { $have = (Get-Item $part).Length }
    if ($have -gt $f.Size) { Remove-Item $part -Force; $have = 0 }   # longer than the file: start over
    # A complete .part (a run stopped while verifying) goes straight to the check; curl would refuse to resume it.
    for ($try = 1; $have -lt $f.Size -and $try -le 5; $try++) {
        & $curl -L --fail --retry 5 --retry-delay 5 --continue-at - --output $part $url
        if ($LASTEXITCODE -eq 0) { break }
        if ($LASTEXITCODE -eq 22 -or $try -eq 5) { throw ('Download failed (curl exit {0}): {1}' -f $LASTEXITCODE, $url) }
        Write-Host ('Interrupted (curl exit {0}); resuming...' -f $LASTEXITCODE) -ForegroundColor Yellow
        Start-Sleep -Seconds 5
    }
    if ((Get-Item $part).Length -ne $f.Size) {
        throw ('{0}: got {1} bytes, expected {2}. Run this again to resume.' -f $f.File, (Get-Item $part).Length, $f.Size)
    }
    Write-Host 'Verifying SHA-256...'
    $hash = Get-Sha256 $part
    if ($hash -ne $f.Sha256) {
        Remove-Item $part -Force
        throw ('{0}: SHA-256 mismatch (got {1}). The partial file was deleted; run this again.' -f $f.File, $hash)
    }
    Move-Item -LiteralPath $part -Destination $final -Force
    Write-Host ('{0}: verified.' -f $f.File) -ForegroundColor Green
}

Write-Host ''
Write-Host ('{0} is ready. Start it with:  start.bat {1}' -f $spec.Name, $Model) -ForegroundColor Green
