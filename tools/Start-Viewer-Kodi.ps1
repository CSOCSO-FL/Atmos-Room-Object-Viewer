# Start-Viewer-Kodi.ps1  -  "2 - Watch live with Kodi": follows the movie Kodi is playing (on this PC, or on another
# device such as an NVIDIA Shield), reads its Atmos objects straight from the movie file (Live-Mode.ps1), and opens the
# viewer page.   Copyright (c) 2026 CSOCSO. MIT License.
# Kodi needs: Settings > Services > Control > "Allow remote control via HTTP" ON, with a username and password.
# Kodi on another device also needs "Allow remote control from applications on other systems" ON.
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Files)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot                       # the tools folder
$root = Split-Path $here -Parent            # the main folder (index.html lives here)
$connFile = Join-Path $here 'kodi-connection.txt'
[System.Net.WebRequest]::DefaultWebProxy = $null   # talk to Kodi directly, never through a Windows proxy setting

function Stop-Here([string]$msg) { Write-Host $msg; Read-Host 'Press Enter to close'; exit 1 }
$exeEnd = if ($IsMacOS) { '' } else { '.exe' }   # on a Mac (PowerShell 7) the programs have no .exe ending
foreach ($x in ('ffmpeg' + $exeEnd), ('truehdd' + $exeEnd), 'Live-Chunk.ps1', 'Live-Mode.ps1') { if (-not (Test-Path (Join-Path $here $x))) { Stop-Here "$x was not found in the tools folder." } }
$page = Join-Path $root 'index.html'
if (-not (Test-Path $page)) { Stop-Here 'index.html (the viewer) was not found in the main folder (the one above tools).' }

# ---------- Kodi connection: asked once, then remembered (address, port, username and password) in tools\kodi-connection.txt ----------
function Read-Conn {
  $c = @{ host = '127.0.0.1'; port = '8080'; user = 'kodi'; password = ''; saved = $false }
  if (Test-Path -LiteralPath $connFile) {
    foreach ($l in (Get-Content -LiteralPath $connFile)) {
      if ($l -match '^\s*(host|port|user|password)\s*=\s*(.*)$') { $c[$matches[1]] = $matches[2].Trim() }
    }
    $c.saved = $true
  }
  return $c
}
function Ask-Conn($c) {
  Write-Host ''
  Write-Host 'Kodi connection (as set in Kodi: Settings > Services > Control). Press Enter to keep the value in [ ].'
  Write-Host 'Kodi on this PC: keep 127.0.0.1. Kodi on a Shield or another device: type its IP address (Kodi shows it in Settings > System information).'
  $v = Read-Host "Kodi address [$($c.host)]"; if ($v) { $c.host = $v.Trim() }
  $v = Read-Host "Port [$($c.port)]"; if ($v) { $c.port = $v.Trim() }
  $v = Read-Host "Username [$($c.user)]"; if ($v) { $c.user = $v.Trim() }
  $s = Read-Host 'Password (nothing shows while you type)' -AsSecureString
  $c.password = (New-Object System.Net.NetworkCredential('', $s)).Password
  Set-Content -LiteralPath $connFile -Value @("host=$($c.host)", "port=$($c.port)", "user=$($c.user)", "password=$($c.password)") -Encoding UTF8
  Write-Host 'Remembered for next time (delete kodi-connection.txt in the tools folder to type them again).'
  return $c
}
$conn = Read-Conn
if (-not $conn.saved) { $conn = Ask-Conn $conn }

# one connection to Kodi that stays open (much faster than a new one for every question, which matters for a Shield)
Add-Type -AssemblyName System.Net.Http
$hh = New-Object System.Net.Http.HttpClientHandler; $hh.UseProxy = $false
$hc = New-Object System.Net.Http.HttpClient($hh); $hc.Timeout = [TimeSpan]::FromSeconds(3)
$rpcId = 0; $lastCode = 0
function Kodi([string]$method, [string]$paramsJson = '') {
  $script:rpcId++; $script:lastCode = 0
  $body = '{"jsonrpc":"2.0","id":' + $script:rpcId + ',"method":"' + $method + '"'
  if ($paramsJson) { $body += ',"params":' + $paramsJson }
  $body += '}'
  $tok = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("$($conn.user):$($conn.password)"))
  $req = New-Object System.Net.Http.HttpRequestMessage([System.Net.Http.HttpMethod]::Post, "http://$($conn.host):$($conn.port)/jsonrpc")
  $req.Headers.Authorization = New-Object System.Net.Http.Headers.AuthenticationHeaderValue('Basic', $tok)
  $req.Content = New-Object System.Net.Http.StringContent($body, [Text.Encoding]::UTF8, 'application/json')
  $resp = $hc.SendAsync($req).GetAwaiter().GetResult()
  if (-not $resp.IsSuccessStatusCode) { $script:lastCode = [int]$resp.StatusCode; throw "Kodi answered HTTP $($script:lastCode)" }
  $r = $resp.Content.ReadAsStringAsync().GetAwaiter().GetResult() | ConvertFrom-Json
  if ($r.PSObject.Properties.Name -contains 'error') { throw "Kodi said: $($r.error.message)" }
  return $r.result
}

# check the connection (401 = wrong username/password, 404 = something else answers on that port)
$ok = $false
for ($try = 0; $try -lt 3 -and -not $ok; $try++) {
  try { $null = Kodi 'JSONRPC.Ping'; $ok = $true }
  catch {
    $code = $lastCode
    if ($code -eq 401) { Write-Host 'Kodi says the username or password is wrong.' }
    elseif ($code -eq 404) { Write-Host "Something that is not Kodi answers on port $($conn.port). In Kodi, pick another port (for example 8081)." }
    else {
      Write-Host "Can't reach Kodi at $($conn.host):$($conn.port). Is Kodi open, with 'Allow remote control via HTTP' on?"
      if ($conn.host -ne '127.0.0.1' -and $conn.host -ne 'localhost') { Write-Host "Kodi on another device also needs 'Allow remote control from applications on other systems' on." }
      Write-Host "(Details: $($_.Exception.GetBaseException().Message))"
    }
    if ($try -lt 2) { $conn = Ask-Conn $conn }
  }
}
if (-not $ok) { Stop-Here 'Could not connect to Kodi.' }
Write-Host "Connected to Kodi at $($conn.host):$($conn.port)."

# ---------- wait for a movie to play, then find the same file from this PC ----------
function Get-VideoPlayer {
  foreach ($p in @(Kodi 'Player.GetActivePlayers')) { if ($p.type -eq 'video') { return [int]$p.playerid } }
  return -1
}
$vp = Get-VideoPlayer
if ($vp -lt 0) {
  Write-Host 'Start the movie in Kodi now (this window waits for it)...'
  while ($vp -lt 0) { Start-Sleep -Seconds 1; $vp = Get-VideoPlayer }
}
$kodiFile = (Kodi 'Player.GetItem' ('{"playerid":' + $vp + ',"properties":["file"]}')).item.file
Write-Host "Kodi is playing: $kodiFile"

# Kodi's address for the file -> the path this computer uses for the same file
function Convert-KodiPath([string]$p) {
  if ($p -match '^smb://') {
    $rest = $p.Substring(6)
    if ($rest -match '^[^/]*@') { $rest = $rest.Substring($rest.IndexOf('@') + 1) }   # drop a user:password@ part
    $rest = [Uri]::UnescapeDataString($rest)
    if ($IsMacOS) {
      # a Mac reaches smb://server/share/... as /Volumes/share/... once the share is connected in Finder
      $parts = @($rest -split '/', 2)
      if ($parts.Count -lt 2) { return $null }
      return '/Volumes/' + $parts[1]
    }
    return '\\' + ($rest -replace '/', '\')
  }
  if ($IsMacOS -and $p.StartsWith('/')) { return $p }
  if ($p -match '^[A-Za-z]:\\' -or $p.StartsWith('\\')) { return $p }
  return $null
}
$movie = Convert-KodiPath $kodiFile
if ($Files) { foreach ($f in $Files) { if (Test-Path -LiteralPath $f -PathType Leaf) { $movie = $f; break } } }   # a movie file dragged onto the start file wins
if (-not $movie) {
  Stop-Here ("This computer can't open the movie from that Kodi address. It works for movies on this computer or on a network share (smb://).`n" +
             "Movies on a USB drive in the Shield, on NFS, or from streaming add-ons can't be read.")
}
$found = $false; try { $found = Test-Path -LiteralPath $movie } catch { }
if (-not $found) {
  if ($IsMacOS) { Stop-Here ("This Mac can't open: $movie`nIn Finder, choose Go > Connect to Server, type the share's address (for example smb://diskstation/video), connect, then start '2 - Watch live with Kodi' again.") }
  Stop-Here ("This PC can't open: $movie`nOpen that network folder once in File Explorer (sign in if asked, and tick 'Remember my credentials'), then start '2 - Watch live with Kodi' again.")
}

# ---------- live mode ----------
$liveTrack = -1
. (Join-Path $here 'Live-Mode.ps1')
$liveTrack = Find-AtmosTrack $movie
if ($liveTrack -lt 0) { Stop-Here 'This movie has no Dolby TrueHD audio track, so there are no Atmos objects to read. (Dolby Digital Plus Atmos is not supported.)' }
$live = $true
Write-Host "Live: the objects are read straight from the movie (audio track $liveTrack) while Kodi plays it."
$base = [System.IO.Path]::GetFileNameWithoutExtension($movie)
$playerNote = 'Receiver sound (heights apart from the rest) works with mpv only: use 3a - Make Atmos files, then 3b - Watch with receiver sound in mpv.'
function Make-Info { return (@{ name = ($script:base + '.atmos.metadata'); hasMeta = $false; hasAudio = $false; hasLevels = $false; offset = '0:00';
                player = 'Kodi'; hasPlayer = $false; playerNote = $script:playerNote; live = $true } | ConvertTo-Json -Compress) }
$infoJson = Make-Info
$switchNote = ''   # set when Kodi plays another movie that can't be followed

# Kodi started another movie: follow it (the page reloads by itself)
function Switch-Movie([string]$f) {
  $script:kodiFile = $f; $script:switchNote = ''
  $m = Convert-KodiPath $f; $ok2 = $false
  if ($m) { try { $ok2 = Test-Path -LiteralPath $m } catch { } }
  if (-not $ok2) { $script:switchNote = "This computer can't open the movie Kodi is playing now (see the black window)."; Write-Host "Kodi now plays: $f  - this computer can't open that file."; return }
  $trk = Find-AtmosTrack $m
  if ($trk -lt 0) { $script:switchNote = 'The movie Kodi is playing now has no Dolby TrueHD Atmos track.'; Write-Host "Kodi now plays: $m  - no Dolby TrueHD track."; return }
  Reset-Live
  $script:movie = $m; $script:liveTrack = $trk
  $script:base = [System.IO.Path]::GetFileNameWithoutExtension($m)
  $script:infoJson = Make-Info
  Write-Host ''
  Write-Host "Kodi now plays another movie: $m"
  Write-Host "Following it (audio track $trk). The page reloads by itself."
}

# ---------- what Kodi is doing right now ----------
$inv = [System.Globalization.CultureInfo]::InvariantCulture
$lastFileCheck = [DateTime]::MinValue; $sameMovie = $true; $kodiLen = $null
$ks = @{ vp = $vp; t = $null; speed = 0; codec = ''; clock = [System.Diagnostics.Stopwatch]::StartNew(); asked = -1000.0 }
function Get-MovieLength { return $script:kodiLen }
# ask Kodi at most every 250 ms; the page asks 10 times a second, so in between the time is counted forward here
function Update-Kodi {
  $now = $ks.clock.Elapsed.TotalMilliseconds
  if ($now - $ks.asked -lt 250) { return }
  $ks.asked = $now
  if (([DateTime]::Now - $script:lastFileCheck).TotalSeconds -gt 2) {
    $script:lastFileCheck = [DateTime]::Now
    $ks.vp = Get-VideoPlayer
    if ($ks.vp -ge 0) {
      $f = (Kodi 'Player.GetItem' ('{"playerid":' + $ks.vp + ',"properties":["file"]}')).item.file
      if ($f -and $f -ne $script:kodiFile) { Switch-Movie $f }
      $script:sameMovie = ($script:switchNote -eq '')
    }
  }
  if ($ks.vp -lt 0 -or -not $script:sameMovie) { $ks.t = $null; return }
  $p = Kodi 'Player.GetProperties' ('{"playerid":' + $ks.vp + ',"properties":["time","totaltime","speed","currentaudiostream"]}')
  $ks.asked = $ks.clock.Elapsed.TotalMilliseconds   # the time Kodi gave belongs to the moment its answer arrived
  $ks.t = $p.time.hours * 3600 + $p.time.minutes * 60 + $p.time.seconds + $p.time.milliseconds / 1000.0
  $script:kodiLen = $p.totaltime.hours * 3600 + $p.totaltime.minutes * 60 + $p.totaltime.seconds + $p.totaltime.milliseconds / 1000.0
  $ks.speed = $p.speed
  $ks.codec = ''; if ($p.currentaudiostream) { $ks.codec = [string]$p.currentaudiostream.codec }
}
function Get-KodiTime {
  Update-Kodi
  if ($ks.vp -lt 0) { return '{"t":null,"note":"Kodi is not playing a movie"}' }
  if (-not $script:sameMovie) { return '{"t":null,"note":"' + $script:switchNote + '"}' }
  if ($null -eq $ks.t) { return '{"t":null}' }
  $t = $ks.t; if ($ks.speed -eq 1) { $t += ($ks.clock.Elapsed.TotalMilliseconds - $ks.asked) / 1000.0 }
  try { Live-Step ([double]$t) } catch { }
  $p = @{ speed = $ks.speed }
  $pause = if ($p.speed -eq 0) { 'true' } else { 'false' }
  $note = ''
  $codec = $ks.codec
  if ($codec -and $codec -notmatch 'truehd') { $note = ',"note":"Kodi is playing a ' + $codec + ' audio track. The objects still come from the movie' + "'" + 's Atmos track."' }
  if ($p.speed -ne 0 -and $p.speed -ne 1) { $note = ',"note":"Kodi is fast-forwarding or rewinding"' }
  return '{"t":' + $t.ToString('0.###', $inv) + ',"pause":' + $pause + $note + '}'
}

# ---------- the little web server for the page ----------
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
Write-Host 'The objects appear a few seconds after the movie plays, and again a few seconds after each skip.'
Write-Host 'Keep this window open while you watch; close it when you are done.'
try {
  while ($true) {
    $ctx = $http.GetContext()
    $path = $ctx.Request.Url.AbsolutePath
    $type = 'application/json'; $bytes = $null
    if ($path -eq '/time') {
      $j = '{"t":null,"note":"Lost the connection to Kodi"}'
      try { $j = Get-KodiTime } catch { }
      $bytes = [System.Text.Encoding]::UTF8.GetBytes($j)
    } elseif ($path -eq '/info') {
      $bytes = [System.Text.Encoding]::UTF8.GetBytes($infoJson)
    } elseif ($la = Get-LiveAnswer $path $ctx.Request) {
      $type = $la.type; $bytes = $la.bytes; if ($la.status) { $ctx.Response.StatusCode = $la.status }
    } elseif ($path -eq '/mode') {
      $bytes = [System.Text.Encoding]::UTF8.GetBytes('{"ok":true}')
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
  }
} finally { $http.Stop(); Stop-Live }
