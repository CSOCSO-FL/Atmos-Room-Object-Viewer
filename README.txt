ATMOS ROOM OBJECT VIEWER
========================
Watch the audio objects of a Dolby Atmos (TrueHD) movie move around a room, in time with the movie playing in mpv.
Use it only with movies you own. Not made by, or connected to, Dolby. Dolby and Atmos are trademarks of Dolby Laboratories.


WHAT YOU NEED
-------------
Three free programs. Download each one yourself. Every download comes with many files inside it.
Copy ONLY the .exe file into the "tools" folder. NOTHING ELSE. Do not copy any other files or folders from the downloads.
  - mpv      (video player)     https://mpv.io/installation/            (Windows builds)
  - ffmpeg   (audio tools)      https://ffmpeg.org/download.html        (Windows builds)
  - truehdd  (Atmos decoder)    https://github.com/truehdd/truehdd      (see its Releases page)

Which file to copy from each download:
  - mpv:     copy only  mpv.exe
  - ffmpeg:  open the folder called "bin" inside the download and copy only  ffmpeg.exe
             (leave ffplay.exe and ffprobe.exe behind)
  - truehdd: copy only  truehdd.exe
When you are done, the tools folder contains: ffmpeg.exe   mpv.exe   truehdd.exe   (next to the helper files that were already there: AtmosObjectPlayer.exe, Start-Viewer.ps1 and a small text file). Leave those where they are.


STEP 1 - MAKE THE ATMOS DATA (once per movie)
---------------------------------------------
Drag the movie file onto:
  "1 - Make Atmos Files - drag and drop movie file.bat"
  - Audio track: the Atmos track is picked for you. Just press Enter.
  - Start at: type 0 for the beginning, or an exact time like 0:45:00.
  - How long: type all for the whole movie, or a number of minutes from the start point.
    (A short piece is quick. A whole movie takes much longer.)
  - Save the audio for playback: type y or n (Enter = no).
    With y you also get "audio.wav": all the movie's audio channels in one 24-bit file (the fixed channels such as LFE
    first, then the objects), and "audio.txt" listing the channels. The Atmos Object Player plays this file (see below).
    It is big: roughly 2 GB for every hour of movie for each 12 channels, so use a short piece unless you need the
    whole thing. Without it everything else still works.
A new folder called "<movie name> - Atmos data" appears next to the movie. It holds three small files
(plus audio.wav and audio.txt if you said y).
Your movie is never changed or copied.


STEP 2 - WATCH
--------------
Select the movie file AND its "Atmos data" folder, and drag both onto:
  "2 - Start viewer - drag and drop movie and folder.bat"
mpv opens (paused, 800 pixels wide, and always on top of other windows) and the viewer page opens in your browser.
Press the space bar in mpv to start the movie.
The objects move with the movie. If you pause, skip or rewind in mpv, the page follows.
Close mpv when you are done.
(If you want mpv to stop staying on top, click on it and press Shift+T. Press Shift+T again to turn it back on.)


HEARING THE MOVIE ON YOUR RECEIVER (Atmos Object Player, optional)
------------------------------------------------------------------
This plays the movie's audio to your receiver as real Atmos objects and speaker channels, in step with mpv, and lets you
choose what you hear. It is experimental and the result depends on your receiver. Not made by, or connected to, Dolby.
Use only files from films you own.
You need: audio.wav from step 1 (answer y to the audio question).
The program AtmosObjectPlayer.exe comes ready-made in the "tools" folder of the release zip, so there is nothing to build.
The first time it runs, Windows may say "Windows protected your PC", because the program is not code-signed. Choose
"More info", then "Run anyway".
Then, once, in Windows Sound settings, pick your HDMI device and set Spatial sound to "Dolby Atmos for home theater".
Build it yourself instead (optional). If you only have the source, or prefer to build it:
  1. In Visual Studio make a new Console App (C++), set it to x64 and Release.
  2. Put the two files from the app folder (AtmosObjectPlayer.cpp and objects_core.h) into the project folder and use
     AtmosObjectPlayer.cpp as the only source file. Project > Properties > C/C++ > Code Generation > Runtime Library = /MT,
     and C/C++ > Language > C++ Language Standard = C++17.
  3. Build (Release, x64). Copy ONLY AtmosObjectPlayer.exe into the tools folder, next to mpv.exe.
Then use '2 - Start viewer' as always. The player's messages show in the same black window. mpv is muted while the player
plays. On the viewer page a new control appears:
  The viewer page has a slider, "Rest of the audio" (0 to 100%). The sound that is up high, the part meant for your
  ceiling speakers, always plays in full. The slider sets how loud everything else plays: the ear-level sound and the LFE.
    0%    heights only: just the ceiling speakers' sound
    20%   heights in full with a quiet bed of the rest underneath
    100%  all audio, the whole mix (this is where it starts)
A sound near the ceiling counts as height, a sound at ear level counts as the rest, and a sound half way up is split
between the two. You can move the slider at any time, even while the movie plays. mpv stays muted: the player is the only
sound. At start the black window prints a "Channel check": for every channel its loudness, how much of it is bass and how
much of the time its object is up high. A real LFE channel is nearly all bass. The viewer page has a collapsed
explanation under the slider.

Pause, skip and rewind in mpv are followed. Closing mpv closes the player.
If sound and picture are not together, open tools\Start-Viewer.ps1 in Notepad and change  $playerDelayMs = 0  (milliseconds).
If something goes wrong, the player writes %AppData%\Atmos Object Player\log.txt.
Windows allows a limited number of objects at once (the player prints how many). If there are more movie objects than
that, the busiest ones play and the rest stay silent. Heights use the same two-layer trick as the Room Panner.


WATCHING THE MOVIE NEXT TO THE VIEWER
-------------------------------------
By default the page sits in the middle of the browser window and the mpv window can cover part of it.
To fit both on the screen:
  1. Press the "Page to left" button (top of the page, next to Light/Dark). Everything moves to the left side
     and leaves room on the right. The page remembers your choice. Press "Page to center" to go back.
  2. Make the mpv window smaller (drag its corner) and place it on the right, next to the viewer.


WHAT YOU SEE AT THE TOP
-----------------------
  Movie                  The name of the movie.
  Atmos data covers      The part of the movie you made data for, for example 0:45:00 - 0:50:01.
  Objects moving now     How many of the movie's audio objects are active at this moment.
  mpv                    "Following mpv (paused / playing)". If mpv is outside the part you made data for,
                         a red OUT OF RANGE box tells you where to skip the movie to.
  Time code              Time left in the data, then the range. Example:  -2:00 @ 0:45:00 - 0:48:00
                         means 2 minutes of data are left and the data covers 0:45:00 to 0:48:00 of the movie.


THE BUTTONS
-----------
  Trail          Draws a line behind each ball that shows where it just came from, fading out at the tail. Choose Default, Long, Short, or Off for a clean view.
  Labels         Last button, off at start. Shows the object numbers next to the balls and the speaker names
                 (L, C, R, Ls ...).
  Ball size      Large, Medium or Small. Only changes how big the balls are drawn.
  Layout         Chooses which speakers are drawn in the room (5.1, 5.1.2, 7.1.4 ... and where the height
                 speakers are). It does NOT change the sound and it does NOT change how the objects move.
                 Pick what you have in your room, or just leave it on 7.1.4 or 7.1.6. It doesn't really matter.
                 "7.1.6 heights" draws front heights, top middle and rear heights; "7.1.6" draws top front,
                 top middle and top rear.
                 The ceiling speakers are named FHL/FHR (front height), TFL/TFR (top front), TML/TMR (top middle),
                 TRL/TRR (top rear) and RHL/RHR (rear height); left then right.
  Sync time shift (s)
                 A fine adjustment in seconds if the objects look a little early or late compared to the sound.
                 A plus number moves the objects earlier, a minus number moves them later. Normally leave it at 0.
  Top + Side view / 3D view
                 Switches between the 3D room and two flat drawings: Top view (looking down, front of the
                 room at the top) and Side view (front at the left, floor at the bottom, ceiling at the top).
                 The same button switches back.
  Page to left / Page to center
                 Moves the whole page to the left side or back to the middle.
  Light/Dark     Switches between a light and a dark page.


THE 3D ROOM
-----------
  Drag with the mouse            Turn the room.
  Hold Ctrl and drag             Move the room around (it can only move a little).
  Hold Ctrl and use the wheel    Zoom in and out.
  Double-click                   Put everything back.
The blue screen outline is the front of the room. Small circles are the floor speakers. Small orange squares are
the height (ceiling) speakers. Each ball is one audio object. A dashed line drops from each ball to the floor
so you can see how high it is.


THE SPEAKER LEVEL BARS
----------------------
Below the room are three groups of bars: what a 5.1.2, a 7.1.4 and a 7.1.6 system would play right now.
  - Blue bars are the speakers at ear level. Orange bars are the height speakers. The grey bar is the LFE (sub).
  - The bar height is the loudness in dB, from -60 (quiet) up to 0 (full scale). The number above each bar is its dB value.
  - The levels come from the movie's own audio, so the bars rise and fall with the real sound.
  - If the levels file is missing, the bars show each speaker's share of the sound instead of loudness, and the
    page tells you so. Make the data again to get the levels.


THE COLORFUL BARS AT THE BOTTOM OF THE PAGE
-------------------------------------------
"When each object is active" shows one row per audio object across the part of the movie you made data for.
A colored stretch means that object is active (making sound and moving) during that time. The color is the same as
the ball's color in the room, and the thin line shows where you are now. It lets you see when the busy parts
and the quiet parts are. (Clicking it does not move the movie. Use mpv to skip.)
Below it is a list of the objects with whether each is on right now, its x, y and z position.


TIPS
----
  - If Windows asks "Do you want to run this file?" press Run. To stop being asked, untick
    "Always ask before opening this file", or right-click the file > Properties > Unblock.
  - If a folder holds several movies, drag just the one movie file onto step 1.
  - To make mpv start bigger or smaller, open tools\Start-Viewer.ps1 in Notepad and change the number in
    '--autofit=800' (the width in pixels).
  - Long folder names are fine; the tool shortens the data folder name by itself.


CREDITS
-------
  Panning rules measured and modelled by azzy_mazzy (AudioScienceReview forum) from the Dolby Atmos Renderer 5.5.1.
  Design and features by CSOCSO, https://www.youtube.com/@CSOCSO
  Uses mpv, ffmpeg and truehdd (separate projects, not included).

LICENSE: MIT, see LICENSE.txt
