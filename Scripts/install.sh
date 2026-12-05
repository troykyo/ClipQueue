#!/bin/bash
# Builds ClipQueue, installs it in /Applications and starts it.
set -euo pipefail
cd "$(dirname "$0")/.."

./Scripts/build-app.sh
pkill -x ClipQueue 2>/dev/null || true
rm -rf /Applications/ClipQueue.app
cp -R build/ClipQueue.app /Applications/ClipQueue.app
# A rebuild changes the ad-hoc signature, which makes the old permission entry useless.
tccutil reset Accessibility local.clipqueue.app >/dev/null 2>&1 || true
open /Applications/ClipQueue.app
echo "Installed /Applications/ClipQueue.app"
