ATMOS ROOM OBJECT VIEWER
========================

Not made by, or connected to, Dolby. Dolby and Atmos are trademarks of Dolby Laboratories.
Use it only with movies you own.

Download: https://github.com/CSOCSO-FL/Atmos-Room-Object-Viewer/releases/latest/download/Atmos-Room-Object-Viewer.zip

Watch the audio objects of a Dolby Atmos (TrueHD) movie move around a 3D room, in time with the movie playing in mpv or Kodi. Shows live speaker loudness bars for 5.1.2, 7.1.4 and 7.1.6 layouts. Can also play the movie's height sound on its own through your receiver.

WHICH ONE SHOULD I USE?
-----------------------

There are three ways to use it. Each has its own start file in the main folder.

Which player?

- If you already use Kodi (on your PC, or on a separate media player such as an NVIDIA Shield): use "2 - Watch live with Kodi". Keep watching in Kodi as you always do.
- If you don't have Kodi or a media player: use mpv (1 or 3). It is a lot simpler to set up: one free download, no settings. Setting up Kodi just for this is not worth it.

Easiest to set up is not the same as smoothest to watch. For smooth playback, it doesn't matter which player you use: what matters is where the movie file is and how the computer that runs the viewer is connected. Best: the movie is on that computer's own drive, or the computer is connected to the router with a cable. See "How hard is watching live on your setup?" below.

  The movie plays in:
      1 - Watch live with mpv: mpv on this PC or Mac
      2 - Watch live with Kodi: Kodi on this PC or Mac, or on an NVIDIA Shield or other Kodi device
      3a + 3b - Hear the heights on their own: mpv on this PC (Windows only)
  Getting ready:
      1 - Watch live with mpv: None: drag the movie onto the .bat file and go
      2 - Watch live with Kodi: None: play the movie in Kodi then double click on the .bat file
      3a + 3b - Hear the heights on their own: Make the Atmos files first (3a): will take a while to finish. I wouldn't do this for a whole movie. Only certain scenes for demo purposes. (The only extra you get from option 3 is being able to ONLY listen to the height speakers through your receiver.)
  Moving objects in the room:
      1 - Watch live with mpv: Yes
      2 - Watch live with Kodi: Yes
      3a + 3b - Hear the heights on their own: Yes
  Speaker level bars:
      1 - Watch live with mpv: Yes
      2 - Watch live with Kodi: Yes
      3a + 3b - Hear the heights on their own: Yes
  After you skip:
      1 - Watch live with mpv: Objects come back a few seconds later
      2 - Watch live with Kodi: Objects come back a few seconds later
      3a + 3b - Hear the heights on their own: Objects are there right away
  Heights and ear-level sound separately through your receiver:
      1 - Watch live with mpv: No
      2 - Watch live with Kodi: No
      3a + 3b - Hear the heights on their own: Yes: hear the ceiling speakers alone, or mix in as much of the rest as you like
  Disk space:
      1 - Watch live with mpv: None (temporary files are removed when you close it)
      2 - Watch live with Kodi: None
      3a + 3b - Hear the heights on their own: Small files, plus a large audio file (about 2 GB per hour of movie)

In short: to see what the objects do, watch live (1 or 2). To hear the heights on their own through your receiver, prepare the movie once (3a), then watch with 3b.

IMPORTANT: THE VIEWER APP OPENS THE MOVIE FILE ITSELF
-----------------------------------------------------

The viewer app is this tool: the black window plus the page in your browser.

The player (mpv or Kodi) only tells the viewer app which movie is playing and where it is.
To get the Atmos objects, the viewer app then opens the same movie file itself, on the
computer that runs it. So that computer must be able to open the movie file:

- Movie on the computer's own drive: works.
- Movie on a NAS (network drive): works, as long as the computer can open the NAS folder.
  Simple check: if you can open the movie's folder in File Explorer (Windows) or Finder (Mac)
  on that computer, it works.
    Windows: the folder doesn't need a drive letter. An address like \\your-nas\movies
             is enough (use your own NAS name and folder), as long as Windows remembers
             the login.
    Mac:     connect to the share in Finder first (Go > Connect to Server, for example
             smb://your-nas/movies).
- Movie on a USB drive plugged into a separate media player (like a Shield): doesn't work.
  The drive is only connected to the media player, so the computer can't open the file.
  (A USB drive plugged into the computer itself works fine.)
- Movies from streaming add-ons, or on NFS shares: don't work, for the same reason.

HOW HARD IS WATCHING LIVE ON YOUR SETUP?
----------------------------------------

Watching live reads the movie twice: once to play it, and once for the viewer. In a movie file the Atmos sound is mixed in with the video, so the viewer has to read the whole movie, video included (for a 4K movie, roughly 100 Mbit/s or more of real file-copy speed). What matters is how much of that has to travel over the Wi-Fi of the computer that runs the viewer. From hardest to easiest:

1. Hardest: mpv or Kodi plays the movie on the same laptop that runs the viewer, the movie is on a NAS, and the laptop is on Wi-Fi. The laptop's Wi-Fi carries the movie twice: once to play it, once for the viewer.
2. Hard: a separate media player (like an NVIDIA Shield) plays the movie from the NAS, and a laptop on Wi-Fi runs the viewer. The laptop's Wi-Fi carries the movie once, for the viewer only. The media player gets its own copy over its cable. Expect to pause at the start until the page says "Buffer full: press play".
3. Easy: the computer that runs the viewer is connected with a cable, and the movie is on the NAS.
4. Easiest: the movie is on the computer's own drive, and mpv or Kodi plays it on that same computer. No network is used at all.

Wi-Fi can be too slow even with the router in the same room: Wi-Fi often copies files much slower than its advertised speed. Only on Wi-Fi? Pause the movie at the start and wait until the page says "Buffer full: press play" (how long that takes depends on your connection). Or use a 1080p version of the movie, or use 3a + 3b, which reads the movie once ahead of time.

Works with Dolby TrueHD Atmos tracks (Blu-ray and UHD Blu-ray rips). Dolby Digital Plus Atmos (streaming, E-AC-3) is not supported.

HOW IT WORKS
------------

A Dolby Atmos movie track carries, next to the sound, a stream of data that says where each sound object is in the room, moment by moment. Players such as mpv and Kodi don't give that data out: they either send the whole track to your receiver or turn it into sound. So the viewer reads it from the movie file itself:

1. ffmpeg copies the Atmos audio track out of the movie (your movie file is never changed).
2. truehdd decodes it into the object positions, plus the sound of every object.
3. ffmpeg measures how loud every object is, every tenth of a second (for the level bars).
4. The viewer page draws the objects and the bars, and follows the player's playback time, so pause, skip and rewind are followed.

Watching live (1 and 2) does steps 1 to 3 in the background, a short piece at a time: first 20 seconds from where you are, then one minute at a time, always staying about a minute ahead of the movie. After a skip it starts again from the new spot. Nothing is saved next to your movie.

Hear the heights on their own (3a and 3b) does steps 1 to 3 once, for the part of the movie you choose, and saves the results in a folder next to the movie. That folder also holds the sound of every object (audio.wav), which the Atmos Object Player uses to play the heights apart from the rest.

WHAT YOU NEED
-------------

Three free programs. Download each one yourself. Every download comes with many files inside it.

Copy ONLY the .exe file into the tools folder. Nothing else. Do not copy any other files or folders from the downloads.

  - mpv  |  What it does: video player  |  Where: https://mpv.io/installation/ (Windows builds)  |  Needed for: 1, 3b
  - ffmpeg  |  What it does: audio tools  |  Where: https://ffmpeg.org/download.html (Windows builds)  |  Needed for: 1, 2, 3a
  - truehdd  |  What it does: Atmos decoder  |  Where: https://github.com/truehdd/truehdd (see its Releases page)  |  Needed for: 1, 2, 3a
  - AtmosObjectPlayer  |  What it does: plays the heights apart from the rest  |  Where: comes in the download zip (part of this project)  |  Needed for: 3b only

Using Kodi (option 2)? Then you only need ffmpeg and truehdd; Kodi plays the movie. Everyone else: get all three.

Which file to copy from each download:

- mpv: copy only mpv.exe.
- ffmpeg: open the folder called bin inside the download and copy only ffmpeg.exe. Leave ffplay.exe and ffprobe.exe behind.
- truehdd: copy only truehdd.exe.

To hear the heights on their own (3a + 3b) you also need AtmosObjectPlayer.exe in the tools folder. It is part of this project and comes inside the download zip, already in the tools folder. (The GitHub source holds no .exe files; its source code is in the app folder.)

When you are done, the tools folder holds ffmpeg.exe, mpv.exe, truehdd.exe and AtmosObjectPlayer.exe, next to the helper .ps1 files and a small text file. Leave those where they are. Kodi is not needed for 1 and 3; for 2, use your normal Kodi.

1 - WATCH LIVE WITH MPV
-----------------------

The easiest to set up: one free download, no settings. For smooth playback, the movie should be on this computer's own drive, or the computer should be connected to the router with a cable when the movie is on a NAS. On Wi-Fi with the movie on a NAS, this is the hardest case (see "How hard is watching live on your setup?").

1. Drag the movie file onto 1 - Watch live with mpv - drag the movie here.bat.
2. mpv opens (paused, 800 pixels wide, always on top) and the viewer page opens in your browser.
3. Press the space bar in mpv. The objects appear a few seconds later.

Pause, skip and rewind in mpv are followed. After a skip, the page says "Buffering..." for a few seconds. To stop mpv staying on top, click it and press Shift+T (again to turn it back on). Close mpv when you are done; the black window then says Bye and can be closed.

2 - WATCH LIVE WITH KODI (ON THIS PC OR ON A SHIELD)
----------------------------------------------------

Kodi plays the movie, on this PC or on another device such as an NVIDIA Shield. The PC runs the viewer: it asks Kodi over your home network which movie is playing and where it is, and reads the same movie file itself. Kodi's own sound settings don't matter, so Kodi can send the real Atmos to your receiver as usual.

What it needs:

- The movie must be a file this PC can open too: on this PC, or on a network share (NAS) such as \\your-nas\movies\... (use your own NAS name and folder), which Kodi plays as smb://.... Movies on a USB drive plugged into the Shield, on NFS shares, or from streaming add-ons can't be read (see "Important: the viewer app opens the movie file itself" above).
- A PC that stays on while you watch (the Shield can't run the decoder itself).

Set up Kodi (once): in Kodi, open Settings > Services > Control and:

- turn on Allow remote control via HTTP,
- set a Username and a Password,
- note the Port (default 8080; if another program on the PC already uses 8080, choose another, such as 8081),
- for Kodi on a Shield or any other device: also turn on Allow remote control from applications on other systems, and note its IP address (Settings > System information).

To watch (always in this order):

1. First, start the movie in Kodi (on the Shield or on this PC) and let it play.
2. Then, on the PC, double-click 2 - Watch live with Kodi - start while Kodi plays.bat. Don't drag anything onto it: it asks Kodi which movie is playing and finds the file by itself. (If you start it before the movie, it waits until Kodi plays one.)
3. The first time, the black window asks four questions:
   - Kodi address: press Enter for Kodi on this PC (127.0.0.1), or type the Shield's IP address.
   - Port: the port from Kodi's settings.
   - Username: as in Kodi (capital letters count).
   - Password: as in Kodi. Nothing shows while you type; that is normal.

   All four are remembered in tools\kodi-connection.txt, so next time it connects by itself. To type them again (for example after changing the password in Kodi), delete that file. The file is plain text on your PC, so don't share it.
4. The black window shows "Connected to Kodi" and the movie, and the viewer page opens. The objects appear a few seconds later.

Pause, skip and rewind in Kodi are followed. If you start a different movie in Kodi, the viewer switches to it by itself and the page reloads (on Wi-Fi: pause the new movie for a minute or two so the buffer can fill).

3 - HEAR THE HEIGHTS ON THEIR OWN (THROUGH YOUR RECEIVER)
---------------------------------------------------------

The Atmos Object Player plays the movie's sound from your PC to your receiver, in step with mpv. mpv is muted, so the player is the only sound. It lets you hear the height (ceiling) sound alone, or mix in as much of the rest as you like. It is experimental and the result depends on your receiver. Not made by, or connected to, Dolby.

3a - Make the Atmos files (once per movie)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Drag the movie file onto 3a - Make Atmos files for receiver sound - drag the movie here.bat.

- Audio track: the Atmos track is picked for you. Just press Enter.
- Start at: type 0 for the beginning, or an exact time like 0:45:00.
- How long: type all for the whole movie, or a number of minutes from the start point. A short piece is quick; a whole movie takes much longer.
- Save the audio for receiver sound: press Enter (yes). This makes audio.wav: all the movie's audio channels in one 24-bit file, roughly 2 GB for every hour of movie for each 12 channels, so use a short piece unless you need the whole thing. Type n to skip it; the viewer then works without receiver sound.

A new folder called <movie name> - Atmos data appears next to the movie with the files in it. Your movie is never changed or copied.

3b - Watch with receiver sound
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Select the movie file and its "Atmos data" folder, and drag both onto 3b - Watch with receiver sound in mpv - drag the movie and its data folder here.bat.

mpv opens, the viewer page opens, and the Atmos Object Player starts (its messages show in the black window). If the files cover only part of the movie, mpv starts at that part; outside it, a red OUT OF RANGE box tells you where to skip to.

Set up the receiver sound (once):

1. Install the free Dolby Access app (Microsoft Store).
2. In Windows Sound settings, set the Output device to your AV receiver, and set its Spatial sound to Dolby Atmos for home theater.
3. The first time the player runs, Windows may say "Windows protected your PC", because the program is not code-signed. Choose More info, then Run anyway.

To use it: on the viewer page, move the slider Heights volume always 100%, Rest of the audio. You can move it at any time, even while the movie plays.

  - 0%  |  What you hear: heights only: just the sound from the ceiling speakers
  - 20%  |  What you hear: heights in full, with a quiet bed of the rest underneath
  - 100%  |  What you hear: all audio, the whole mix (it starts here)

Ear-level sound and the LFE bass channel count as "the rest". A sound half way up is split between the two.

Good to know:

- Pause, skip and rewind in mpv are followed. Closing mpv closes the player.
- Sound and picture not together? Open tools\Start-Viewer.ps1 in Notepad and change $playerDelayMs = 0 (milliseconds; positive = sound later).
- When the player starts, the black window lists every channel with its loudness. You can ignore that list. It only helps if something sounds wrong.
- No slider on the page? A short note under the seek bar says why (usually AtmosObjectPlayer.exe is missing from the tools folder, or the files were made without the audio).
- Something wrong? The player writes %AppData%\Atmos Object Player\log.txt.
- Windows allows a limited number of objects at once (the player prints how many). If the movie has more, the busiest play and the rest stay silent.

ON A MAC
--------

The two live ways work on a Mac too: 1 - Watch live with mpv and 2 - Watch live with Kodi. Hearing the heights on their own (3a + 3b) needs a Windows PC. The Mac start files are in the Mac folder. The Mac version is new: if something doesn't work, please say so. Mac version is not tested!

What you need (once):

  - PowerShell (free, from Microsoft)  |  Where: https://aka.ms/powershell-release?tag=stable (download the .pkg for macOS and install it)  |  Put it: installs itself
  - mpv (only for 1)  |  Where: https://mpv.io/installation/ (macOS builds)  |  Put it: mpv.app in your Applications folder, or in the tools folder
  - ffmpeg  |  Where: https://ffmpeg.org/download.html (macOS builds; you need the single file called ffmpeg)  |  Put it: tools folder
  - truehdd  |  Where: https://github.com/truehdd/truehdd (on its Releases page, download truehdd-...-universal-macOS.zip; it works on Intel and Apple Silicon Macs; inside is the file called truehdd)  |  Put it: tools folder

The first time you open a Mac start file, macOS may say it can't be opened because it is from an unidentified developer. Control-click (or right-click) the file, choose Open, then Open again. You only do this once per file. If it says you don't have permission, open Terminal, type chmod +x  (with a space), drag the start file into the Terminal window and press Return.

The start files also get ffmpeg, truehdd and mpv in the tools folder ready to run (macOS blocks programs downloaded from the internet until they are allowed once).

1 - Watch live with mpv (Mac): double-click Mac/1 - Watch live with mpv.command. A Terminal window opens and asks for the movie: drag the movie file into that window and press Return. (A Mac can't drop files onto a start file, so you drag it into the window instead.) mpv and the viewer page open; press the space bar in mpv.

No Atmos sound from a Mac: a Mac can't send Dolby TrueHD Atmos to your receiver (a macOS limit,
for every player). With mpv or Kodi on the Mac itself, you see the objects, but the receiver gets
7.1 without heights. For real Atmos sound, play the movie via Kodi on a separate media player
(like an NVIDIA Shield) and use the Mac only for the viewer app (option 2).

2 - Watch live with Kodi (Mac): first start the movie in Kodi (on the Mac or on a Shield), then double-click Mac/2 - Watch live with Kodi.command. Don't drag anything into it. The Kodi set-up and the four questions are the same as on Windows (see "2 - Watch live with Kodi" above). For movies on a network share (NAS): connect to the share in Finder first (Go > Connect to Server, for example smb://your-nas/movies), so the Mac can open the same file Kodi plays.

HEARING THE FULL ATMOS MIX ON YOUR RECEIVER WHILE WATCHING LIVE
---------------------------------------------------------------

The viewer app doesn't play any sound itself. The sound comes from your player (Kodi or mpv),
which sends the movie's real Atmos to your receiver ("passthrough"):

- mpv (Windows, option 1): passthrough is ON by default. In Windows Sound settings, set the
  Output device to your AV receiver (it usually shows the receiver's name). If you hear no sound
  or mpv gets stuck (for example when the sound goes through your TV or headphones), open
  tools\Start-Viewer.ps1 in Notepad and change $passthrough = $true to $false. mpv then plays
  normal decoded sound instead.
  (3b never uses passthrough: there the Atmos Object Player plays the sound.)
- Kodi on a PC or media player: set up Kodi's audio passthrough as usual
  (Settings > System > Audio: Allow passthrough, Dolby TrueHD on). On a Windows PC, also
  choose a passthrough device that starts with "WASAPI:" and shows your receiver, for example
  "WASAPI: HDMI - AV Receiver (...)" or one with your receiver's brand name.
  TrueHD Atmos only passes through on WASAPI. Your receiver plays the real Atmos while
  the viewer app shows the objects.
- On a Mac: not possible. macOS can't send Dolby TrueHD Atmos to a receiver, so mpv or Kodi
  on a Mac gives 7.1 without heights. Use Kodi on a separate media player (like a Shield) for the sound.

Passthrough doesn't need the Dolby Access app. Dolby Access is only needed for
3b (hearing the heights on their own), see section 3.

WATCHING THE MOVIE NEXT TO THE VIEWER
-------------------------------------

1. Press Page to left (top of the page, next to Light/Dark). Everything moves to the left side and leaves room on the right. The page remembers your choice. Press Page to center to go back.
2. Make the mpv window smaller (drag its corner) and place it on the right, next to the viewer.

WHAT YOU SEE AT THE TOP
-----------------------

- Movie - the name of the movie.
- Atmos data covers - the part of the movie you made files for, for example 0:45:00 - 0:50:01. When watching live, it is called Buffered and shows how far ahead the objects have been read, for example up to 0:58:38 (47 s ahead).
- mpv / Kodi - "Following mpv (paused / playing)" or "Following Kodi ...", or a short note, for example when Kodi plays a non-Atmos audio track.
- Time code - time left in what has been read, then the range. -2:00 @ 0:45:00 - 0:48:00 means 2 minutes are left and the range is 0:45:00 to 0:48:00 of the movie. When watching live, it shows the time like a video player instead (0:57:51 / 2:09:00   Buffered 47 s ahead), with a bar: the bright part is played, the light part is buffered.

THE BUTTONS
-----------

- Trail - a line behind each ball showing where it just came from, fading out at the tail. Choose Default, Long, Short or Off.
- Labels - (last button, off at start) shows the object numbers next to the balls and the speaker names (L, C, R, Ls ...).
- Ball size - Large, Medium or Small. Only changes how big the balls are drawn.
- Layout - chooses which speakers are drawn in the room. It does not change the sound and does not change how the objects move. Pick what you have in your room, or leave it on 7.1.4 or 7.1.6. It doesn't really matter. 7.1.6 heights draws front heights, top middle and rear heights; 7.1.6 draws top front, top middle and top rear. The ceiling speakers are named FHL/FHR (front height), TFL/TFR (top front), TML/TMR (top middle), TRL/TRR (top rear) and RHL/RHR (rear height); left then right.
- Sync time shift (s) - a fine adjustment in seconds if the objects look a little early or late compared to the sound. Plus moves the objects earlier, minus moves them later. Normally leave it at 0.
- Top + Side view / 3D view - switches between the 3D room and two flat drawings: Top view (looking down, front of the room at the top) and Side view (front at the left, floor at the bottom, ceiling at the top). The same button switches back.
- Page to left / Page to center - moves the whole page to the left side or back to the middle.
- Light/Dark - switches between a light and a dark page.

THE 3D ROOM
-----------

- Drag with the mouse: turn the room.
- Hold Ctrl and drag: move the room around (it can only move a little).
- Hold Ctrl and use the mouse wheel: zoom in and out.
- Double-click: put everything back.

The blue screen outline is the front of the room. Small circles are the floor speakers. Small orange squares are the height (ceiling) speakers. Each ball is one audio object. A dashed line drops from each ball to the floor so you can see how high it is.

THE SPEAKER LEVEL BARS
----------------------

Below the room are three groups of bars: what a 5.1.2, a 7.1.4 and a 7.1.6 system would play right now.

- Blue bars are the speakers at ear level, orange bars are the height speakers, the grey bar is the LFE (sub).
- The bar height is the loudness in dB, from -60 (quiet) up to 0 (full scale). The number above each bar is its dB value.
- The levels come from the movie's own audio, so the bars rise and fall with the real sound.
- If the loudness is missing (for example, files made with an older version), the bars show each speaker's share of the sound instead, and the page tells you so.

THE COLORFUL BARS AT THE BOTTOM OF THE PAGE
-------------------------------------------

"When each object is active" shows one row per audio object across the part of the movie that has been read. A colored stretch means that object is active during that time. The color is the same as the ball's color in the room, and the thin line shows where you are now. Clicking it does not move the movie; use the player to skip. Below it is a list of the objects with whether each is on right now, its x, y and z position.

TROUBLESHOOTING
---------------

- "Windows protected your PC" or "Do you want to run this file?" - press More info > Run anyway, or Run. To stop being asked, untick "Always ask before opening this file", or right-click the file > Properties > Unblock.
- "This movie has no Dolby TrueHD audio track" - the movie's Atmos is Dolby Digital Plus (E-AC-3), or it has no Atmos. Only TrueHD Atmos works.
- Kodi: "the username or password is wrong" (401) - check them in Kodi (Settings > Services > Control). Delete tools\kodi-connection.txt and start file 2 again to type them again.
- Kodi: "Something that is not Kodi answers on port ..." (404) - another program on the PC uses that port. In Kodi, choose another port (for example 8081), delete tools\kodi-connection.txt, and start file 2 again.
- Kodi: "Can't reach Kodi" - Kodi must be open, with Allow remote control via HTTP on. For a Shield: also Allow remote control from applications on other systems, and the right IP address.
- Kodi: "This PC can't open ..." - the computer can't reach the movie file (see "Important: the viewer app opens the movie file itself"). Open that network folder once in File Explorer (sign in if asked, and tick Remember my credentials), then start file 2 again. On a Mac: connect the share in Finder (Go > Connect to Server).
- The objects take long to appear, or it keeps saying Buffering - a few seconds after starting or skipping is normal. If it keeps running out, the computer can't read the movie fast enough, which is usual over Wi-Fi (see "How hard is watching live on your setup?" near the top). The black window shows how long each piece took, for example 60 s of movie read in 46 s [copying from the drive 36 s, decoding 2 s, loudness 7 s]. If "copying from the drive" is close to the piece length, the network is the limit: connect that computer with a cable, or pause the movie for a minute or two to fill the buffer first.
- Two viewers at once - this works (each gets its own page and mpv), for example to compare watching live with the saved files.

TIPS
----

- If a folder holds several movies, drag just the one movie file.
- Long folder names are fine; the tool shortens the data folder name by itself.
- To make mpv start bigger or smaller, open tools\Start-Viewer.ps1 in Notepad and change the number in '--autofit=800' (the width in pixels).

CREDITS
-------

- Panning rules measured and modelled by azzy_mazzy (AudioScienceReview forum) from the Dolby Atmos Renderer 5.5.1.
- Design and features by CSOCSO - https://www.youtube.com/@CSOCSO
- Uses mpv, ffmpeg and truehdd (separate projects, not included).

LICENSE
-------

MIT, see LICENSE.txt.
