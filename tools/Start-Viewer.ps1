# Start-Viewer.ps1  -  starts mpv, opens the viewer page and tells the page what time mpv is at.
# Two ways (the start file sets ATMOS_MODE):
#   live  = "1 - Watch live with mpv": the objects are read straight from the movie while it plays (Live-Mode.ps1)
#   saved = "3b - Watch with receiver sound in mpv": uses the Atmos files made by "3a - Make Atmos files"
# Copyright (c) 2026 CSOCSO. MIT License.
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Files)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot                       # the tools folder (this file lives here, next to mpv.exe)
$root = Split-Path $here -Parent            # the main folder (index.html lives here)
$pipeName = 'mpvatmos' + $PID   # a fresh name each time, so an old mpv can never be picked up by mistake
$exeEnd = if ($IsMacOS) { '' } else { '.exe' }   # on a Mac (PowerShell 7) the programs have no .exe ending
# Sound: with $passthrough = $false, mpv decodes the movie's audio and plays it on Windows' default sound device.
# Passthrough: when watching live (option 1), mpv sends the movie's real Atmos to the receiver.
# This needs the receiver's HDMI output to be the Windows default sound device. Without a receiver there
# (for example sound through the TV or headphones), mpv plays no sound or gets stuck: then set this to $false.
# (3b and Macs never use passthrough.)
$passthrough = $true
# Extra delay (milliseconds) for the Atmos Object Player, if the objects arrive before or after the picture on your receiver.
# Positive = sound later, negative = sound earlier. Only used when AtmosObjectPlayer.exe is in this folder.
$playerDelayMs = 0

function Stop-Here([string]$msg) { Write-Host $msg; Read-Host 'Press Enter to close'; exit 1 }
$mode = if ($env:ATMOS_MODE -eq 'live') { 'live' } else { 'saved' }
if ($IsMacOS -and $mode -ne 'live') { Stop-Here 'On a Mac only watching live works (the receiver sound needs Windows).' }
$liveName = '1 - Watch live with mpv'; $makeName = '3a - Make Atmos files'; $savedName = '3b - Watch with receiver sound in mpv'

# what was dropped: the movie file and/or the folder with its Atmos data (a folder alone also works if the movie is inside it)
if (-not $Files -or $Files.Count -eq 0) {
  if ($mode -eq 'live') { Stop-Here "Drag the movie file onto the '$liveName' file." }
  Stop-Here "Drag the movie file and its Atmos data folder onto the '$savedName' file."
}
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
$meta = $null; $audio = $null; $levels = $null; $startFile = $null; $audioWav = $null; $audioTxt = $null
if ($mode -eq 'live') { $cands = @() }
foreach ($d in $cands) {
  # short names (inside the data folder) first, then the older long names
  foreach ($pre in @('', ($base + '.'))) {
    $g = Join-Path $d ($pre + 'atmos.metadata')
    if (Test-Path -LiteralPath $g) {
      $meta = $g
      $lg = Join-Path $d ($pre + 'levels.txt'); if (Test-Path -LiteralPath $lg) { $levels = $lg }
      $startFile = Join-Path $d ($pre + 'start.txt')
      $aw = Join-Path $d ($pre + 'audio.wav'); if (Test-Path -LiteralPath $aw) { $audioWav = $aw; $audioTxt = Join-Path $d ($pre + 'audio.txt') }
      break
    }
  }
  if ($meta) { break }
}
$live = $false; $liveTrack = -1
if ($mode -eq 'live') {
  foreach ($x in ('ffmpeg' + $exeEnd), ('truehdd' + $exeEnd), 'Live-Chunk.ps1', 'Live-Mode.ps1') { if (-not (Test-Path (Join-Path $here $x))) { Stop-Here "$x was not found in the tools folder." } }
  $ffmpegExe = Join-Path $here ('ffmpeg' + $exeEnd)
  $ErrorActionPreference = 'Continue'
  $lines = @(& $ffmpegExe -hide_banner -i $movie 2>&1 | ForEach-Object { "$_" })
  $ErrorActionPreference = 'Stop'
  $n = 0; $hd = -1
  foreach ($l in $lines) { if ($l -match 'Stream #\S+.*Audio: ') { if ($liveTrack -lt 0 -and $l -match 'Atmos') { $liveTrack = $n }; if ($hd -lt 0 -and $l -match 'truehd') { $hd = $n }; $n++ } }
  if ($liveTrack -lt 0) { $liveTrack = $hd }
  if ($liveTrack -lt 0) { Stop-Here 'This movie has no Dolby TrueHD audio track, so there are no Atmos objects to read. (Dolby Digital Plus Atmos is not supported.)' }
  $live = $true
  Write-Host "Live: the objects are read straight from the movie (audio track $liveTrack) while it plays."
} elseif (-not $meta) {
  Stop-Here "No Atmos files found for this movie. Drag the movie onto '$makeName' first (answer y to the audio question), then drag the movie and its new data folder onto '$savedName'. Or just watch with '$liveName'."
}

$mpv = Join-Path $here ('mpv' + $exeEnd)
if ($IsMacOS -and -not (Test-Path $mpv)) {
  # on a Mac, mpv may also be the mpv app (in tools or in Applications) or installed with Homebrew
  foreach ($c in (Join-Path $here 'mpv.app/Contents/MacOS/mpv'), '/Applications/mpv.app/Contents/MacOS/mpv', '/opt/homebrew/bin/mpv', '/usr/local/bin/mpv') { if (Test-Path $c) { $mpv = $c; break } }
}
if (-not (Test-Path $mpv)) { Stop-Here "mpv$exeEnd was not found in the tools folder." }
$page = Join-Path $root 'index.html'
if (-not (Test-Path $page)) { Stop-Here 'index.html (the viewer) was not found in the main folder (the one above tools).' }

# the time the clip started at (written by the Make Atmos Files step), if there is one
$offset = '0:00'
if ($meta) {
  if ($startFile -and (Test-Path -LiteralPath $startFile)) { $offset = (Get-Content $startFile -TotalCount 1).Trim() }
}
$infoJson = (@{ name = ($base + '.atmos.metadata'); audio = [System.IO.Path]::GetFileName($audio); hasMeta = [bool]$meta; hasAudio = [bool]$audio; hasLevels = [bool]$levels; offset = $offset } | ConvertTo-Json -Compress)

$sockPath = Join-Path ([System.IO.Path]::GetTempPath()) ($pipeName + '.sock')   # Mac: mpv's control connection is a socket file
$ipc = if ($IsMacOS) { $sockPath } else { "\\.\pipe\$pipeName" }
$args2 = @("--input-ipc-server=$ipc", '--pause', '--keep-open=yes', '--force-window=yes', '--ontop', '--autofit=800', '--hwdec=auto-safe', ("--log-file=" + (Join-Path $here 'mpv-log.txt')))
if (-not $IsMacOS) { $args2 += '--ao=wasapi' }
# passthrough only when watching live on Windows: in 3b mpv is muted while the Atmos Object Player plays, and a passthrough stream can't be muted
if ($passthrough -and $mode -eq 'live' -and -not $IsMacOS) { $args2 += @('--audio-spdif=ac3,eac3,dts,dts-hd,truehd', '--audio-exclusive=yes') }
# the clip start in seconds (the Atmos Object Player needs it)
$secs = 0.0
if ($offset -match ':') { foreach ($p in ($offset -split ':')) { $secs = $secs * 60 + [double]::Parse($p, [Globalization.CultureInfo]::InvariantCulture) } }
else { [void][double]::TryParse($offset, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$secs) }
# if the Atmos data was made from a later point in the movie, start mpv at that point
if ($offset -and $offset -notmatch '^[0:.]+$') { $args2 += "--start=$offset" }
$args2 += $movie
Write-Host 'Starting mpv (it starts paused)...'
Start-Process -FilePath $mpv -ArgumentList ($args2 | ForEach-Object { '"' + $_ + '"' }) | Out-Null

# connect to mpv's control pipe (Windows) or socket (Mac)
$tries = 0
if ($IsMacOS) {
  $pipe = $null
  while (-not $pipe) {
    try {
      $sock = New-Object System.Net.Sockets.Socket([System.Net.Sockets.AddressFamily]::Unix, [System.Net.Sockets.SocketType]::Stream, [System.Net.Sockets.ProtocolType]::Unspecified)
      $sock.Connect((New-Object System.Net.Sockets.UnixDomainSocketEndPoint($sockPath)))
      $pipe = New-Object System.Net.Sockets.NetworkStream($sock, $true)
    } catch { Start-Sleep -Milliseconds 500 }
    $tries++
    if (-not $pipe -and $tries -gt 40) { Stop-Here 'Could not connect to mpv.' }
  }
} else {
  $pipe = New-Object System.IO.Pipes.NamedPipeClientStream('.', $pipeName, [System.IO.Pipes.PipeDirection]::InOut)
  while (-not $pipe.IsConnected) {
    try { $pipe.Connect(500) } catch { }
    $tries++
    if ($tries -gt 40) { Stop-Here 'Could not connect to mpv.' }
  }
}
# if AtmosObjectPlayer.exe is in the tools folder and the audio files exist, start it: it plays the movie audio to your receiver
$player = Join-Path $here 'AtmosObjectPlayer.exe'
$hasPlayer = $false
$playerNote = ''
$modeFile = Join-Path ([System.IO.Path]::GetTempPath()) ('atmos-player-mode-' + $pipeName + '.txt')
if ((-not $IsMacOS) -and (Test-Path -LiteralPath $player) -and $audioWav -and (Test-Path -LiteralPath $audioTxt) -and $meta) {
  [System.IO.File]::WriteAllText($modeFile, '100')
  $pa = @($pipeName, $audioWav, $audioTxt, $meta, $secs.ToString([Globalization.CultureInfo]::InvariantCulture), [string]$playerDelayMs, $modeFile)
  Start-Process -FilePath $player -ArgumentList ($pa | ForEach-Object { '"' + $_ + '"' }) -NoNewWindow | Out-Null
  $hasPlayer = $true
  Write-Host 'Atmos Object Player started (its messages show in this window). Use the slider on the viewer page to choose how much of the rest of the audio you hear.'
} elseif ($live) {
  $playerNote = 'Receiver sound (heights apart from the rest) needs the Atmos files: use 3a - Make Atmos files, then 3b - Watch with receiver sound in mpv.'
} elseif (Test-Path -LiteralPath $player) {
  $playerNote = 'This movie has no audio.wav, so there is no sound option. Run 3a - Make Atmos files again and answer y to the audio question.'
  Write-Host $playerNote
} elseif ($audioWav) {
  $playerNote = 'AtmosObjectPlayer.exe is not in the tools folder, so there is no sound option. Copy it from the release zip into the tools folder and start the viewer again.'
  Write-Host $playerNote
}
$infoJson = $infoJson -replace '\}$', (',"hasPlayer":' + $hasPlayer.ToString().ToLower() + ',"playerNote":"' + $playerNote + '","live":' + $live.ToString().ToLower() + '}')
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

# ---------- live mode (shared with the Kodi helper) ----------
function Get-MovieLength { return (Get-MpvProperty 'duration') }
. (Join-Path $here 'Live-Mode.ps1')

# find a free port (an old helper window may still be holding 8766)
$http = $null; $port = 0
foreach ($p in 8766..8790) {
  $h = New-Object System.Net.HttpListener
  $h.Prefixes.Add("http://127.0.0.1:$p/")
  try { $h.Start(); $http = $h; $port = $p; break } catch { $h.Close() }
}
if (-not $http) { Stop-Here 'Could not open a connection port. Close any old black helper windows and try again.' }
Open-Page "http://127.0.0.1:$port/"
Write-Host ''
Write-Host "The viewer page is open at http://127.0.0.1:$port/"
if ($meta) { Write-Host 'The Atmos data is loaded for you. Press the space bar in mpv to start the movie.' }
elseif ($live) { Write-Host 'Press the space bar in mpv to start the movie. The objects appear a few seconds later, and again a few seconds after each skip.' }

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
        if ($live -and $null -ne $t) { try { Live-Step ([double]$t) } catch { } }
        $ts = if ($null -eq $t) { 'null' } else { ([double]$t).ToString('0.###', $inv) }
        $ps = if ($p -eq $true) { 'true' } else { 'false' }
        $bytes = [System.Text.Encoding]::UTF8.GetBytes("{`"t`":$ts,`"pause`":$ps}")
      } catch { $bytes = [System.Text.Encoding]::UTF8.GetBytes('{"closed":true}'); $closed = $true }
    } elseif ($path -eq '/info') {
      $bytes = [System.Text.Encoding]::UTF8.GetBytes($infoJson)
    } elseif ($path -eq '/meta' -and $meta) {
      $type = 'text/plain; charset=utf-8'
      $bytes = [System.IO.File]::ReadAllBytes($meta)
    } elseif ($path -eq '/mode') {
      # v = 0 to 100: how loud the rest of the audio plays (0 = heights only, 100 = all audio)
      $v = $ctx.Request.QueryString['v']
      if ($hasPlayer -and $v -match '^\d{1,3}$' -and [int]$v -le 100) { [System.IO.File]::WriteAllText($modeFile, $v) }
      $bytes = [System.Text.Encoding]::UTF8.GetBytes('{"ok":true}')
    } elseif ($path -eq '/levels' -and $levels) {
      $type = 'text/plain; charset=utf-8'
      $bytes = [System.IO.File]::ReadAllBytes($levels)
    } elseif ($path -eq '/audiohead' -and $audio) {
      # only the first 64 KB of the big audio file: it holds the length
      $type = 'application/octet-stream'
      $fs = [System.IO.File]::Open($audio, 'Open', 'Read', 'ReadWrite')
      try { $n = [Math]::Min(65536, $fs.Length); $bytes = New-Object byte[] $n; [void]$fs.Read($bytes, 0, $n); $ctx.Response.Headers.Add('X-File-Size', [string]$fs.Length) } finally { $fs.Dispose() }
    } elseif ($live -and ($la = Get-LiveAnswer $path $ctx.Request)) {
      $type = $la.type; $bytes = $la.bytes; if ($la.status) { $ctx.Response.StatusCode = $la.status }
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
} finally {
  $http.Stop()
  if ($live) { Stop-Live }
}
Write-Host 'mpv was closed. Bye.'
