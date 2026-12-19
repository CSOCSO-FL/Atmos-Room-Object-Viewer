# Live-Mode.ps1  -  the live mode shared by Start-Viewer.ps1 (mpv) and Start-Viewer-Kodi.ps1 (Kodi).
# Reads the Atmos objects straight from the movie while it plays: Live-Chunk.ps1 decodes one short piece at a time
# in the background, staying about a minute ahead of the player.   Copyright (c) 2026 CSOCSO. MIT License.
# The helper that dot-sources this file sets $here, $movie and $liveTrack, and defines Get-MovieLength (seconds, or $null).

# on a Mac the programs have no .exe ending ($IsMacOS is only set by PowerShell 7 on a Mac; on Windows PowerShell 5.1 it is empty)
$exeEnd = if ($IsMacOS) { '' } else { '.exe' }
$ffmpegExe = Join-Path $here ('ffmpeg' + $exeEnd); $truehddExe = Join-Path $here ('truehdd' + $exeEnd); $chunkScript = Join-Path $here 'Live-Chunk.ps1'
$psExe = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName   # powershell.exe on Windows, pwsh on a Mac

# which audio track holds the Atmos (the first one ffmpeg calls Atmos, else the first TrueHD one); -1 if none
function Find-AtmosTrack([string]$file) {
  $ErrorActionPreference = 'Continue'
  $lines = @(& $ffmpegExe -hide_banner -i $file 2>&1 | ForEach-Object { "$_" })
  $n = 0; $atmos = -1; $hd = -1
  foreach ($l in $lines) {
    if ($l -match 'Stream #\S+.*Audio: ') {
      if ($atmos -lt 0 -and $l -match 'Atmos') { $atmos = $n }
      if ($hd -lt 0 -and $l -match 'truehd') { $hd = $n }
      $n++
    }
  }
  if ($atmos -ge 0) { return $atmos } else { return $hd }
}

$liveDir = Join-Path ([System.IO.Path]::GetTempPath()) ('atmos-live-' + $PID)
$chunks = New-Object System.Collections.ArrayList
$job = $null; $chunkId = 0; $liveVer = 0; $runEnd = -1.0; $stopAhead = $false; $movieLen = 0.0; $failStart = -100.0
$movieId = 0          # goes up when the helper switches to another movie (the page then reloads)
$aheadTarget = 45.0   # seconds to keep read ahead; grows when reading is slow (for example over Wi-Fi), see Live-Step
$invL = [System.Globalization.CultureInfo]::InvariantCulture
function Start-Chunk([double]$s, [double]$len) {
  $script:chunkId++
  $out = Join-Path $liveDir ('c' + $script:chunkId)
  $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $chunkScript, '-Ffmpeg', $ffmpegExe, '-Truehdd', $truehddExe, '-Movie', $movie,
         '-Track', [string]$liveTrack, '-Start', $s.ToString('0.###', $invL), '-Len', $len.ToString('0.###', $invL), '-Out', $out)
  $sp = @{ FilePath = $psExe; ArgumentList = ($a | ForEach-Object { '"' + $_ + '"' }); PassThru = $true }
  if ($IsMacOS) { $sp.RedirectStandardOutput = '/dev/null' } else { $sp.WindowStyle = 'Hidden' }
  $pr = Start-Process @sp
  $script:job = @{ proc = $pr; id = $script:chunkId; start = $s; len = $len; out = $out; began = [DateTime]::Now }
}
function Stop-Chunk {
  $ErrorActionPreference = 'Continue'
  if ($script:job) {
    try {
      if (-not $script:job.proc.HasExited) {
        if ($IsMacOS) { & pkill -TERM -P $script:job.proc.Id 2>$null; Stop-Process -Id $script:job.proc.Id -Force -ErrorAction SilentlyContinue }
        else { & taskkill /PID $script:job.proc.Id /T /F 2>$null | Out-Null }
      }
    } catch { }
    $script:job = $null
  }
}
function Remove-Chunk($c) { Remove-Item -LiteralPath (Split-Path $c.meta -Parent) -Recurse -Force -ErrorAction SilentlyContinue }
function Live-Step([double]$t) {
  $ErrorActionPreference = 'Continue'
  if ($script:movieLen -le 0) { $d = Get-MovieLength; if ($d) { $script:movieLen = [double]$d } }
  # a piece finished?
  if ($script:job -and $script:job.proc.HasExited) {
    $j = $script:job; $script:job = $null
    $dt = Join-Path $j.out 'done.txt'; $line = ''
    if (Test-Path -LiteralPath $dt) { $line = [string](Get-Content -LiteralPath $dt -TotalCount 1) }
    if ($line -match '^([\d.]+);([\d.]+)(;([\d.]+);([\d.]+);([\d.]+))?$') {
      $parts = if ($matches[3]) { '  [copying from the drive {0} s, decoding {1} s, loudness {2} s]' -f $matches[4], $matches[5], $matches[6] } else { '' }
      $st = [double]::Parse($matches[1], $invL); $en = [double]::Parse($matches[2], $invL)
      if ($script:movieLen -gt 0 -and $en -ge $script:movieLen - 0.5) { $script:stopAhead = $true }
      [void]$script:chunks.Add(@{ id = $j.id; start = $st; end = $en; meta = (Join-Path $j.out 'x.atmos.metadata') })
      $script:runEnd = $en; $script:liveVer++
      $took = ([DateTime]::Now - $j.began).TotalSeconds; $h = [TimeSpan]::FromSeconds([math]::Floor($en))
      # slow reading: keep a bigger buffer, so the next piece is always ready in time (twice a minute's reading time, plus a margin)
      if ($j.len -ge 30) { $script:aheadTarget = [math]::Max(45.0, [math]::Min(240.0, 2.0 * $took * 60.0 / $j.len + 15.0)) }
      Write-Host (('Buffered up to {0:0}:{1:00}:{2:00}  ({3:0} s of movie read in {4:0.0} s)' -f [math]::Floor($h.TotalHours), $h.Minutes, $h.Seconds, $j.len, $took) + $parts + ('  buffer goal {0:0} s' -f $script:aheadTarget))
    } else { $script:stopAhead = $true }   # nothing could be read there (the end of the movie, or a bad spot)
  }
  $runStart = if ($script:chunks.Count) { $script:chunks[0].start } else { -1.0 }
  $inRun = ($script:chunks.Count -gt 0 -and $t -ge $runStart - 0.3 -and $t -lt $script:runEnd)
  $behind = ($script:chunks.Count -gt 0 -and $t -ge $script:runEnd -and $t -lt $script:runEnd + 30)
  if ($script:job) {
    if ($inRun -or $behind -or ($t -ge $script:job.start - 3 -and $t -lt $script:job.start + $script:job.len + 30)) { return }
    Stop-Chunk                                  # mpv skipped away from the piece being read
  }
  if ($behind -and -not $script:stopAhead) { Start-Chunk $script:runEnd 60; return }   # decoding fell a little behind: carry on
  if (-not $inRun) {
    if ($script:stopAhead -and [math]::Abs($t - $script:failStart) -lt 5) { return }
    # a skip (or the very start): begin again right here, with a short first piece so the objects appear quickly
    foreach ($c in $script:chunks) { Remove-Chunk $c }
    $script:chunks.Clear(); $script:runEnd = -1.0; $script:stopAhead = $false; $script:liveVer++
    $s = [math]::Max(0.0, $t - 0.5); $script:failStart = $s
    Start-Chunk $s 20
    return
  }
  # stay about a minute ahead of mpv, and forget pieces that are well behind
  if (-not $script:stopAhead -and $script:runEnd - $t -lt $script:aheadTarget) { Start-Chunk $script:runEnd 60; return }
  while ($script:chunks.Count -gt 1 -and $script:chunks[0].end -lt $t - 90) { Remove-Chunk $script:chunks[0]; $script:chunks.RemoveAt(0); $script:liveVer++ }
}


# answers the page's /live and /chunk... questions; returns $null for any other address
function Get-LiveAnswer([string]$path, $req) {
  $inv = [System.Globalization.CultureInfo]::InvariantCulture
  if ($path -eq '/live') {
    $cj = ($script:chunks | ForEach-Object { $hl = if (Test-Path -LiteralPath (Join-Path (Split-Path $_.meta -Parent) 'levels.txt')) { 'true' } else { 'false' }
      '{"id":' + $_.id + ',"start":' + $_.start.ToString('0.###', $inv) + ',"end":' + $_.end.ToString('0.###', $inv) + ',"lv":' + $hl + '}' }) -join ','
    $busy = if ($script:job) { 'true' } else { 'false' }
    $jst = if ($script:job) { $script:job.start.ToString('0.###', $inv) } else { 'null' }
    return @{ type = 'application/json'; bytes = [System.Text.Encoding]::UTF8.GetBytes('{"ver":' + $script:liveVer + ',"busy":' + $busy + ',"jobStart":' + $jst + ',"len":' + ([double]$script:movieLen).ToString('0.###', $inv) + ',"movie":' + $script:movieId + ',"goal":' + ([double]$script:aheadTarget).ToString('0', $inv) + ',"chunks":[' + $cj + ']}') }
  }
  if ($path -eq '/chunk' -or $path -eq '/chunklevels') {
    $c = $script:chunks | Where-Object { [string]$_.id -eq $req.QueryString['id'] } | Select-Object -First 1
    $f = ''
    if ($c) { $f = if ($path -eq '/chunk') { $c.meta } else { Join-Path (Split-Path $c.meta -Parent) 'levels.txt' } }
    if ($f -and (Test-Path -LiteralPath $f)) { return @{ type = 'text/plain; charset=utf-8'; bytes = [System.IO.File]::ReadAllBytes($f) } }
    return @{ type = 'text/plain'; bytes = [byte[]]@(); status = 404 }
  }
  return $null
}

# open a web address in the default browser
function Open-Page([string]$url) { if ($IsMacOS) { & open $url } else { Start-Process $url } }

# forget everything read so far (used when Kodi starts another movie)
function Reset-Live {
  Stop-Chunk
  foreach ($c in $script:chunks) { Remove-Chunk $c }
  $script:chunks.Clear(); $script:runEnd = -1.0; $script:stopAhead = $false; $script:movieLen = 0.0; $script:failStart = -100.0
  $script:aheadTarget = 45.0; $script:liveVer++; $script:movieId++
}

function Stop-Live { Stop-Chunk; Remove-Item -LiteralPath $script:liveDir -Recurse -Force -ErrorAction SilentlyContinue }
