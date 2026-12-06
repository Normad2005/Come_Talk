#!/bin/bash
set -euo pipefail
udid=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
for runtime in sorted(devices, reverse=True):
    if ".iOS-" not in runtime: continue
    phones = [d for d in devices[runtime] if d["name"].startswith("iPhone")]
    if phones:
        print(min(phones, key=lambda d: (d["name"] != "iPhone 17 Pro", len(d["name"])))["udid"])
        break
else: sys.exit("No iPhone simulator is installed")
')
xcrun simctl bootstatus "$udid" -b
xcrun simctl install "$udid" "$APP"
bundle=$(plutil -extract CFBundleIdentifier raw "$APP/Info.plist")
mkdir -p captures
for screen in home tasks chat; do
  result=$(SIMCTL_CHILD_PREVIEW_SCREEN="$screen" xcrun simctl launch --terminate-running-process "$udid" "$bundle")
  echo "$screen $result"
  sleep 10
  if ! kill -0 "$(echo "$result" | awk '{print $NF}')" 2>/dev/null; then
    xcrun simctl spawn "$udid" log show --last 25s --predicate 'process == "Come_Talk"' | tail -60
    exit 1
  fi
  xcrun simctl io "$udid" screenshot "captures/$screen.png"
done
