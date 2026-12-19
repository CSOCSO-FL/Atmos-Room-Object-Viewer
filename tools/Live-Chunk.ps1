# Live-Chunk.ps1  -  decodes one short piece of a movie's Atmos track for the live mode of Start-Viewer.ps1.
# Same method as "3a - Make Atmos files" (copy the track, decode it, measure the loudness), without the questions.
# Copyright (c) 2026 CSOCSO. MIT License.
param([string]$Ffmpeg, [string]$Truehdd, [string]$Movie, [int]$Track, [string]$Start, [string]$Len, [string]$Out)
$ErrorActionPreference = 'Continue'
$inv = [System.Globalization.CultureInfo]::InvariantCulture
New-Item -ItemType Directory -Force -Path $Out | Out-Null
$done = Join-Path $Out 'done.txt'
try {
  $startS = [double]::Parse($Start, $inv); $lenS = [double]::Parse($Len, $inv)
  $sw = [System.Diagnostics.Stopwatch]::StartNew(); $tCopy = 0.0; $tDecode = 0.0; $tLevels = 0.0   # how long each part takes
  # cutting from the middle starts at the closest keyframe, which can be before the asked time: find where it really starts
  $probe = Join-Path $Out 'probe.mka'
  & $Ffmpeg -y -hide_banner -loglevel fatal -ss $Start -i $Movie -map "0:a:$Track" -c copy -copyts -frames:a 3 $probe 2>$null
  $astart = $startS
  if (Test-Path -LiteralPath $probe) {
    $txt = (& $Ffmpeg -hide_banner -i $probe 2>&1 | ForEach-Object { "$_" }) -join "`n"
    if ($txt -match 'start:\s*([\d.]+)') { $astart = [double]::Parse($matches[1], $inv) }
  }
  $thd = Join-Path $Out 'x.thd'
  & $Ffmpeg -y -hide_banner -loglevel fatal -ss $Start -i $Movie -t $Len -map "0:a:$Track" -c copy $thd 2>$null
  if (-not (Test-Path -LiteralPath $thd) -or (Get-Item -LiteralPath $thd).Length -lt 1000) { Set-Content -LiteralPath $done -Value 'failed'; exit }
  $tCopy = $sw.Elapsed.TotalSeconds
  & $Truehdd decode $thd --output-path (Join-Path $Out 'x') 2>$null | Out-Null
  $tDecode = $sw.Elapsed.TotalSeconds - $tCopy
  if (Test-Path -LiteralPath (Join-Path $Out 'x.atmos.audio')) {
    Push-Location -LiteralPath $Out
    & $Ffmpeg -y -hide_banner -loglevel fatal -i 'x.atmos.audio' -af 'asetnsamples=n=4800:p=0,astats=metadata=1:reset=1:measure_overall=none:measure_perchannel=RMS_level,ametadata=mode=print:file=levels.txt' -f null - 2>$null
    Pop-Location
  }
  $tLevels = $sw.Elapsed.TotalSeconds - $tCopy - $tDecode
  Remove-Item -LiteralPath $thd, (Join-Path $Out 'x.atmos.audio'), $probe -ErrorAction SilentlyContinue
  if (Test-Path -LiteralPath (Join-Path $Out 'x.atmos.metadata')) {
    Set-Content -LiteralPath $done -Value ($astart.ToString('0.###', $inv) + ';' + ($astart + $lenS).ToString('0.###', $inv) + ';' +
      $tCopy.ToString('0.0', $inv) + ';' + $tDecode.ToString('0.0', $inv) + ';' + $tLevels.ToString('0.0', $inv))
  } else { Set-Content -LiteralPath $done -Value 'failed' }
} catch { Set-Content -LiteralPath $done -Value 'failed' }
