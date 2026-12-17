#!/bin/bash
# Takes every app under the given folders, the apps inside an app included, out of this Mac's Launch Services database.
# Xcode registers each app it builds, and macOS keeps the entry after the app is gone. A script that builds or unpacks an
# app calls this as it ends, before it removes the app: a path that no longer exists cannot be unregistered. A failure
# stops nothing.
# usage: Scripts/unregister.sh <folder or app>...
set -uo pipefail
lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
for place in "$@"; do
  [ -d "$place" ] || continue
  find "$place" -type d -name '*.app' -exec "$lsregister" -u {} \; >/dev/null 2>&1
done
exit 0
