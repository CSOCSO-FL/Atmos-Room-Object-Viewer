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
When you are done, the tools folder contains: ffmpeg.exe   mpv.exe   truehdd.exe   (next to the helper files that were already there: Start-Viewer.ps1, objects-wav-delay.lua and a small text file). Leave those where they are.


STEP 1 - MAKE THE ATMOS DATA (once per movie)
---------------------------------------------
Drag the movie file onto:
  "1 - Make Atmos Files - drag and drop movie file.bat"
  - Audio track: the Atmos track is picked for you. Just press Enter.
  - Start at: type 0 for the beginning, or an exact time like 0:45:00.
  - How long: type all for the whole movie, or a number of minutes from the start point.
    (A short piece is quick. A whole movie takes much longer.)
  - Save just the objects as one WAV file: type y or n (Enter = no).
    With y you also get "objects.wav": only the sound of the audio objects (no fixed bed channels), 24-bit, one channel
    per object. A small "objects.txt" says which object is which channel. You can listen to it in mpv (see below)
    or open it in an audio editor. It is big: about 0.5 GB per object for every hour of movie, so use a short piece
    unless you need the whole thing.
A new folder called "<movie name> - Atmos data" appears next to the movie. It holds three small files
(plus objects.wav and objects.txt if you said y).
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


HEARING ONLY THE OBJECTS (if you made objects.wav)
--------------------------------------------------
mpv starts on the movie's normal Atmos audio. The objects.wav file is loaded too, as an extra audio track. To change:
  1. Click once on the mpv window so it is the active window.
  2. Press the g key, then the a key.  (g, then a: you do not hold them together.)
  3. A list of the audio tracks appears. Choose the one called objects.wav (use the arrow keys and Enter, or click it).
  4. To go back, press g then a again and choose the movie's own audio track (the one marked TrueHD Atmos).
You can also right-click the mpv window > Audio > Track.
You hear only the sound that the audio objects carry, so you can tell what the movie sends as objects (voices, music,
effects) and what it keeps in the fixed channels. Give it a second after you switch. If you skip around in the movie
while the objects track is playing, it stays in step with the picture.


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
  Trail          Draws a line behind each ball that shows where it just came from, fading out at the tail. Choose Default, Long, Shortest, or Off for a clean view.
  Labels         Shows the object numbers next to the balls and the speaker names (L, C, R, Ls ...). Turn it off
                 for a clean view.
  Ball size      Normal, Medium or Small. Only changes how big the balls are drawn.
  Layout         Chooses which speakers are drawn in the room (5.1, 5.1.2, 7.1.4 ... and where the height
                 speakers are). It does NOT change the sound and it does NOT change how the objects move.
                 Pick what you have in your room, or just leave it on 7.1.4 or 7.1.6. It doesn't really matter.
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
Below it is a list of the objects with whether each is on right now, its x, y and z position, and how much it moves.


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
  Viewer by CSOCSO, https://www.youtube.com/@CSOCSO
  Uses mpv, ffmpeg and truehdd (separate projects, not included).

LICENSE: MIT, see LICENSE.txt
