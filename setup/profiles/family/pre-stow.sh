#!/bin/bash
# Folders the chromium module stows single files into. Without them stow would link the whole
# folder into the repo, and Chromium and other apps write their own icons there.
set -euo pipefail

mkdir -p ~/.local/share/icons/hicolor/256x256/apps
