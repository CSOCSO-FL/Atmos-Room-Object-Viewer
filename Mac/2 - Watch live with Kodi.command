#!/bin/zsh
# Atmos Room Object Viewer - Watch live with Kodi (Mac)
# First start the movie in Kodi, then double-click this file.
cd "$(dirname "$0")/.."
echo "Atmos Room Object Viewer - Watch live with Kodi"
echo "Start the movie in Kodi (on this Mac or on a Shield) first."
echo
source "Mac/mac-setup.sh" || exit 1
"$PWSH" -NoProfile -File "tools/Start-Viewer-Kodi.ps1"
read -r "?Press Return to close"
