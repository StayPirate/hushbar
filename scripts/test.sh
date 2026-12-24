#!/bin/sh
# Runs the tests with either full Xcode or only the Command Line Tools.
set -eu
cd "$(dirname "$0")/.."

# The Command Line Tools include Swift Testing, but SwiftPM does not find its macro plugin there.
plugins="$(xcode-select -p)/usr/lib/swift/host/plugins/testing"
if [ -d "$plugins" ]; then
    set -- -Xswiftc -plugin-path -Xswiftc "$plugins" "$@"
fi
swift test "$@"
