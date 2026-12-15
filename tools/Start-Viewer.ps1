# Start-Viewer.ps1  -  starts mpv, opens the viewer page with the Atmos data already loaded,
# and tells the page what time mpv is at.   Copyright (c) 2026 CSOCSO. MIT License.
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Files)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot                       # the tools folder (this file lives here, next to mpv.exe)
$root = Split-Path $here -Parent            # the main folder (index.html lives here)
$pipeName = 'mpvatmos' + $PID   # a fresh name each time, so an old mpv can never be picked up by mistake
# Normal sound (mpv decodes the movie's audio and plays it on Windows' default sound device).
# Set to $true only to send the raw Atmos signal to a receiver; that needs the receiver's HDMI output
# to be the Windows default sound device and to support it, otherwise mpv gets stuck.
$passthrough = $false

function Stop-Here([string]$msg) { Write-Host $msg; Read-Host 'Press Enter to close'; exit 1 }

# what was dropped: the movie file and/or the folder with its Atmos data (a folder alone also works if the movie is inside it)
if (-not $Files -or $Files.Count -eq 0) { Stop-Here "Drag the movie file and its Atmos data folder onto the '2 - Start viewer' file." }
$exts = '.mkv', '.mp4', '.m2ts', '.mov', '.m4v', '.avi', '.ts'
$movie = $null; $dataDir = $null
foreach ($f in $Files) {
  if (Test-Path -LiteralPath $f -PathType Container) { if (-not $dataDir) { $dataDir = $f } }
  elseif (Test-Path -LiteralPath $f -PathType Leaf) { if (-not $movie) { $movie = $f } }
}
if (-not $movie) {
  if (-not $dataDir) { Stop-Here "Not found: $($Files[0])" }
  $movies = @(Get-ChildItem -LiteralPath $dataDir -File | Where-Object { $exts -contains $_.Extension.ToLower() })
  if ($movies.Count -eq 0) { Stop-Here "There is no movie file in this folder: $dataDir. Drag the movie file together with the data folder." }
  # if there are several movies, take the one that already has its Atmos data made
  $pick = $movies | Where-Object { Test-Path -LiteralPath (Join-Path $dataDir ($_.BaseName + '.atmos.metadata')) } | Select-Object -First 1
  if (-not $pick) { $pick = $movies[0] }
  $movie = $pick.FullName
}
$mdir = Split-Path $movie -Parent
$base = [System.IO.Path]::GetFileNameWithoutExtension($movie)
# look for the data: in the dropped folder, then in the "<movie> - Atmos data" folder next to the movie, then next to the movie
$short = if ($base.Length -gt 50) { $base.Substring(0, 50) } else { $base }
$cands = @(); if ($dataDir) { $cands += $dataDir }
$cands += (Join-Path $mdir ($short + ' - Atmos data')); $cands += (Join-Path $mdir ($base + ' - Atmos data')); $cands += $mdir
$meta = $null; $audio = $null; $levels = $null; $startFile = $null; $objWav = $null
foreach ($d in $cands) {
  # short names (inside the data folder) first, then the older long names
  foreach ($pre in @('', ($base + '.'))) {
    $g = Join-Path $d ($pre + 'atmos.metadata')
    if (Test-Path -LiteralPath $g) {
      $meta = $g
      $lg = Join-Path $d ($pre + 'levels.txt'); if (Test-Path -LiteralPath $lg) { $levels = $lg }
      $startFile = Join-Path $d ($pre + 'start.txt')
      $ow = Join-Path $d ($pre + 'objects.wav'); if (Test-Path -LiteralPath $ow) { $objWav = $ow }
      break
    }
  }
  if ($meta) { break }
}
if (-not $meta) { Write-Host "No Atmos data found for this movie yet. Run '1 - Make Atmos Files' on the movie first." }

$mpv = Join-Path $here 'mpv.exe'
if (-not (Test-Path $mpv)) { Stop-Here 'mpv.exe was not found in the tools folder.' }
$page = Join-Path $root 'index.html'
if (-not (Test-Path $page)) { Stop-Here 'index.html (the viewer) was not found in the main folder (the one above tools).' }

# the time the clip started at (written by the Make Atmos Files step), if there is one
$offset = '0:00'
if ($meta) {
  if ($startFile -and (Test-Path -LiteralPath $startFile)) { $offset = (Get-Content $startFile -TotalCount 1).Trim() }
}
$infoJson = (@{ name = ($base + '.atmos.metadata'); audio = [System.IO.Path]::GetFileName($audio); hasMeta = [bool]$meta; hasAudio = [bool]$audio; hasLevels = [bool]$levels; offset = $offset } | ConvertTo-Json -Compress)

$args2 = @("--input-ipc-server=\\.\pipe\$pipeName", '--pause', '--keep-open=yes', '--force-window=yes', '--ontop', '--autofit=800', '--hwdec=auto-safe', '--ao=wasapi', "--log-file=$here\mpv-log.txt")
if ($passthrough) { $args2 += @('--audio-spdif=ac3,eac3,dts,dts-hd,truehd', '--audio-exclusive=yes') }
# if the objects WAV file was made too, load it into mpv as an extra audio track (choose it in mpv: Audio > Track)
if ($objWav) {
  $secs = 0.0
  if ($offset -match ':') { foreach ($p in ($offset -split ':')) { $secs = $secs * 60 + [double]::Parse($p, [Globalization.CultureInfo]::InvariantCulture) } }
  else { [void][double]::TryParse($offset, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$secs) }
  $args2 += "--audio-file=$objWav"
  $args2 += "--script=$here\objects-wav-delay.lua"
  $args2 += ('--script-opts=atmos-delay=' + $secs.ToString([Globalization.CultureInfo]::InvariantCulture))
  Write-Host 'The objects WAV file was added to mpv as an extra audio track (Audio > Track).'
}
# if the Atmos data was made from a later point in the movie, start mpv at that point
if ($offset -and $offset -notmatch '^[0:.]+$') { $args2 += "--start=$offset" }
$args2 += $movie
Write-Host 'Starting mpv (it starts paused)...'
Start-Process -FilePath $mpv -ArgumentList ($args2 | ForEach-Object { '"' + $_ + '"' }) | Out-Null

# connect to mpv's control pipe
$pipe = New-Object System.IO.Pipes.NamedPipeClientStream('.', $pipeName, [System.IO.Pipes.PipeDirection]::InOut)
$tries = 0
while (-not $pipe.IsConnected) {
  try { $pipe.Connect(500) } catch { }
  $tries++
  if ($tries -gt 40) { Stop-Here 'Could not connect to mpv.' }
}
$reader = New-Object System.IO.StreamReader($pipe)
$writer = New-Object System.IO.StreamWriter($pipe)
$writer.AutoFlush = $true

function Get-MpvProperty([string]$name) {
  $id = Get-Random -Minimum 1000 -Maximum 99999999
  $writer.WriteLine("{`"command`":[`"get_property`",`"$name`"],`"request_id`":$id}")
  while ($true) {
    $line = $reader.ReadLine()
    if ($null -eq $line) { throw 'mpv closed' }
    $j = $line | ConvertFrom-Json
    if ($j.PSObject.Properties.Name -contains 'request_id' -and $j.request_id -eq $id) {
      if ($j.error -eq 'success') { return $j.data } else { return $null }
    }
  }
}

# find a free port (an old helper window may still be holding 8766)
$http = $null; $port = 0
foreach ($p in 8766..8790) {
  $h = New-Object System.Net.HttpListener
  $h.Prefixes.Add("http://127.0.0.1:$p/")
  try { $h.Start(); $http = $h; $port = $p; break } catch { $h.Close() }
}
if (-not $http) { Stop-Here 'Could not open a connection port. Close any old black helper windows and try again.' }
Start-Process "http://127.0.0.1:$port/"
Write-Host ''
Write-Host "The viewer page is open at http://127.0.0.1:$port/"
if ($meta) { Write-Host 'The Atmos data is loaded for you. Press the space bar in mpv to start the movie.' }
else { Write-Host "No Atmos data was found for this movie: run '1 - Make Atmos Files' on it first. Then press the space bar in mpv." }
Write-Host 'Close mpv when you are done. Keep this window open while you watch.'
$inv = [System.Globalization.CultureInfo]::InvariantCulture
try {
  while ($true) {
    $ctx = $http.GetContext()
    $path = $ctx.Request.Url.AbsolutePath
    $type = 'application/json'; $closed = $false; $bytes = $null
    if ($path -eq '/time') {
      try {
        $t = Get-MpvProperty 'time-pos'; $p = Get-MpvProperty 'pause'
        $ts = if ($null -eq $t) { 'null' } else { ([double]$t).ToString('0.###', $inv) }
        $ps = if ($p -eq $true) { 'true' } else { 'false' }
        $bytes = [System.Text.Encoding]::UTF8.GetBytes("{`"t`":$ts,`"pause`":$ps}")
      } catch { $bytes = [System.Text.Encoding]::UTF8.GetBytes('{"closed":true}'); $closed = $true }
    } elseif ($path -eq '/info') {
      $bytes = [System.Text.Encoding]::UTF8.GetBytes($infoJson)
    } elseif ($path -eq '/meta' -and $meta) {
      $type = 'text/plain; charset=utf-8'
      $bytes = [System.IO.File]::ReadAllBytes($meta)
    } elseif ($path -eq '/levels' -and $levels) {
      $type = 'text/plain; charset=utf-8'
      $bytes = [System.IO.File]::ReadAllBytes($levels)
    } elseif ($path -eq '/audiohead' -and $audio) {
      # only the first 64 KB of the big audio file: it holds the length
      $type = 'application/octet-stream'
      $fs = [System.IO.File]::Open($audio, 'Open', 'Read', 'ReadWrite')
      try { $n = [Math]::Min(65536, $fs.Length); $bytes = New-Object byte[] $n; [void]$fs.Read($bytes, 0, $n); $ctx.Response.Headers.Add('X-File-Size', [string]$fs.Length) } finally { $fs.Dispose() }
    } elseif ($path -eq '/' -or $path -eq '/index.html') {
      $type = 'text/html; charset=utf-8'
      $bytes = [System.IO.File]::ReadAllBytes($page)
    } else {
      $ctx.Response.StatusCode = 404; $bytes = [byte[]]@()
    }
    $ctx.Response.ContentType = $type
    $ctx.Response.Headers.Add('Cache-Control', 'no-store')
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $ctx.Response.Close()
    if ($closed) { break }
  }
} finally { $http.Stop() }
Write-Host 'mpv was closed. Bye.'
