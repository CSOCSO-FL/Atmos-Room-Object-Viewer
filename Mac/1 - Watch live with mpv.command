#!/bin/zsh
# Atmos Room Object Viewer - Watch live with mpv (Mac)
cd "$(dirname "$0")/.."
echo "Atmos Room Object Viewer - Watch live with mpv"
echo
source "Mac/mac-setup.sh" || exit 1
echo "Drag the movie file into this window, then press Return:"
read -r MOVIE
MOVIE=${(Q)MOVIE}            # undo the \ escapes Terminal adds to dragged file names
MOVIE=${MOVIE%% }
if [[ ! -f "$MOVIE" ]]; then echo "Not found: $MOVIE"; read -r "?Press Return to close"; exit 1; fi
ATMOS_MODE=live "$PWSH" -NoProfile -File "tools/Start-Viewer.ps1" "$MOVIE"
read -r "?Press Return to close"
