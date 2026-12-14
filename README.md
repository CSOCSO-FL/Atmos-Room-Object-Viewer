# Atmos Room Object Viewer

## [Download zip](https://github.com/CSOCSO-FL/Atmos-Room-Object-Viewer/raw/main/Atmos-Room-Object-Viewer.zip)

Watch the audio objects of a Dolby Atmos (TrueHD) movie move around a 3D room, in time with the movie playing in mpv. Shows live speaker loudness bars for 5.1.2, 7.1.4 and 7.1.6 layouts.

Use it only with movies you own. Not made by, or connected to, Dolby. Dolby and Atmos are trademarks of Dolby Laboratories.

## What you need

Three free programs. Download each one yourself. Every download comes with many files inside it.

**Copy ONLY the `.exe` file into the `tools` folder. Nothing else.** Do not copy any other files or folders from the downloads.

| Program | What it does | Where |
|---|---|---|
| mpv | video player | https://mpv.io/installation/ (Windows builds) |
| ffmpeg | audio tools | https://ffmpeg.org/download.html (Windows builds) |
| truehdd | Atmos decoder | https://github.com/truehdd/truehdd (see its Releases page) |

Which file to copy from each download:

- **mpv:** copy only `mpv.exe`.
- **ffmpeg:** open the folder called `bin` inside the download and copy only `ffmpeg.exe`. Leave `ffplay.exe` and `ffprobe.exe` behind.
- **truehdd:** copy only `truehdd.exe`.

When you are done, the `tools` folder contains exactly these three programs next to the helper file that was already there: `ffmpeg.exe`, `mpv.exe`, `truehdd.exe`.

## Step 1 - make the Atmos data (once per movie)

Drag the movie file onto **`1 - Make Atmos Files - drag and drop movie file.bat`**

- Audio track: the Atmos track is picked for you. Just press Enter.
- Start at: type `0` for the beginning, or an exact time like `0:45:00`.
- How long: type `all` for the whole movie, or a number of minutes from the start point. A short piece is quick; a whole movie takes much longer.

A new folder called `<movie name> - Atmos data` appears next to the movie. It holds three small files. Your movie is never changed or copied.

## Step 2 - watch

Select the movie file **and** its "Atmos data" folder, and drag both onto **`2 - Start viewer - drag and drop movie and folder.bat`**

mpv opens (paused) and the viewer page opens in your browser. Press the space bar in mpv to start the movie. The objects move with the movie. If you pause, skip or rewind in mpv, the page follows. Close mpv when you are done.

## Watching the movie next to the viewer

1. Press **Page to left** (top of the page, next to Light/Dark). Everything moves to the left side and leaves room on the right. The page remembers your choice. Press **Page to center** to go back.
2. Make the mpv window smaller (drag its corner) and place it on the right, next to the viewer.

## What you see at the top

- **Movie** - the name of the movie.
- **Atmos data covers** - the part of the movie you made data for, for example `0:45:00 - 0:50:01`.
- **Objects moving now** - how many of the movie's audio objects are active at this moment.
- **mpv** - "Following mpv (paused / playing)". If mpv is outside the part you made data for, a red OUT OF RANGE box tells you where to skip the movie to.
- **Time code** - time left in the data, then the range. `-2:00 @ 0:45:00 - 0:48:00` means 2 minutes of data are left and the data covers 0:45:00 to 0:48:00 of the movie.

## The buttons

- **Trails** - draws a short line behind each ball showing where it just came from.
- **Labels** - shows the object numbers next to the balls and the speaker names (L, C, R, Ls ...).
- **Ball size** - Normal, Medium or Small. Only changes how big the balls are drawn.
- **Layout** - chooses which speakers are drawn in the room. It does **not** change the sound and does **not** change how the objects move. Pick what you have in your room, or leave it on 7.1.4 or 7.1.6. It doesn't really matter.
- **Sync time shift (s)** - a fine adjustment in seconds if the objects look a little early or late compared to the sound. Plus moves the objects earlier, minus moves them later. Normally leave it at 0.
- **Top + Side view / 3D view** - switches between the 3D room and two flat drawings: Top view (looking down, front of the room at the top) and Side view (front at the left, floor at the bottom, ceiling at the top). The same button switches back.
- **Page to left / Page to center** - moves the whole page to the left side or back to the middle.
- **Light/Dark** - switches between a light and a dark page.

## The 3D room

- Drag with the mouse: turn the room.
- Hold Ctrl and drag: move the room around (it can only move a little).
- Hold Ctrl and use the mouse wheel: zoom in and out.
- Double-click: put everything back.

The blue screen outline is the front of the room. Small circles are the floor speakers. Small orange squares are the height (ceiling) speakers. Each ball is one audio object. A dashed line drops from each ball to the floor so you can see how high it is.

## The speaker level bars

Below the room are three groups of bars: what a 5.1.2, a 7.1.4 and a 7.1.6 system would play right now.

- Blue bars are the speakers at ear level, orange bars are the height speakers, the grey bar is the LFE (sub).
- The bar height is the loudness in dB, from -60 (quiet) up to 0 (full scale). The number above each bar is its dB value.
- The levels come from the movie's own audio, so the bars rise and fall with the real sound.
- If the levels file is missing, the bars show each speaker's share of the sound instead of loudness, and the page tells you so. Make the data again to get the levels.

## The colorful bars at the bottom of the page

"When each object is active" shows one row per audio object across the part of the movie you made data for. A colored stretch means that object is active during that time. The color is the same as the ball's color in the room, and the thin line shows where you are now. Clicking it does not move the movie; use mpv to skip. Below it is a list of the objects with whether each is on right now, its x, y and z position, and how much it moves.

## Tips

- If Windows asks "Do you want to run this file?" press Run. To stop being asked, untick "Always ask before opening this file", or right-click the file > Properties > Unblock.
- If a folder holds several movies, drag just the one movie file onto step 1.
- Long folder names are fine; the tool shortens the data folder name by itself.

## Credits

- Panning rules measured and modelled by **azzy_mazzy** (AudioScienceReview forum) from the Dolby Atmos Renderer 5.5.1.
- Viewer by **CSOCSO** - https://www.youtube.com/@CSOCSO
- Uses mpv, ffmpeg and truehdd (separate projects, not included).

## License

MIT, see `LICENSE.txt`.
