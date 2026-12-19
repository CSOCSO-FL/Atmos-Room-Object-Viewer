# Shared by the Mac start files: finds PowerShell and gets the programs in the tools folder ready to run.
PWSH=""
for p in pwsh /usr/local/bin/pwsh /opt/homebrew/bin/pwsh /usr/local/microsoft/powershell/7/pwsh; do
  if command -v "$p" >/dev/null 2>&1; then PWSH=$(command -v "$p"); break; fi
done
if [[ -z "$PWSH" ]]; then
  echo "PowerShell is not installed. It is free from Microsoft:"
  echo "  https://aka.ms/powershell-release?tag=stable  (download the .pkg for macOS and install it)"
  echo "Then start this file again."
  read -r "?Press Return to close"
  return 1
fi
# programs downloaded from the internet are blocked by macOS until they are allowed once:
# make them runnable and lift the download block, only for these programs in the tools folder
for f in tools/ffmpeg tools/truehdd tools/mpv; do
  if [[ -f "$f" ]]; then chmod +x "$f" 2>/dev/null; xattr -d com.apple.quarantine "$f" 2>/dev/null; fi
done
return 0
