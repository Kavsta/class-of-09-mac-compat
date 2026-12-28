#!/bin/sh

# Launch the complete macOS build from the adjacent game folder.

set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
GAME_DIR="$ROOT_DIR/Class of 09 The Re Up"
APP_PATH="$GAME_DIR/C09RU.app"
GAME_SCRIPT="$GAME_DIR/game/script.rpyc"
NATIVE_BIN="$APP_PATH/Contents/MacOS/C09RU"

show_error() {
    printf '\n%s\n' "$1" >&2
    if [ -x /usr/bin/osascript ]; then
        /usr/bin/osascript -e 'display dialog "Class of 09: The Re-Up could not start. See the Terminal window for details." with title "Class of 09: The Re-Up" buttons {"OK"} default button "OK"' >/dev/null 2>&1 || true
    fi
    exit 1
}

if [ ! -d "$GAME_DIR" ]; then
    show_error "Could not find the game folder named Class of 09 The Re Up next to this launcher."
fi

if [ ! -s "$APP_PATH/Contents/Info.plist" ] ||
    [ ! -s "$NATIVE_BIN" ] ||
    [ ! -s "$APP_PATH/Contents/MacOS/librenpython.dylib" ] ||
    [ ! -s "$APP_PATH/Contents/MacOS/python" ] ||
    [ ! -s "$GAME_SCRIPT" ] ||
    [ ! -s "$GAME_DIR/renpy/bootstrap.py" ] ||
    [ ! -s "$GAME_DIR/renpy/common/00start.rpyc" ]; then
    show_error "The native app or game files are missing or empty. Re-extract the complete Class of 09: The Re-Up folder."
fi

# Let the native title bar follow the current macOS appearance.
if ! /usr/libexec/PlistBuddy -c 'Set :NSRequiresAquaSystemAppearance false' "$APP_PATH/Contents/Info.plist" >/dev/null 2>&1; then
    /usr/libexec/PlistBuddy -c 'Add :NSRequiresAquaSystemAppearance bool false' "$APP_PATH/Contents/Info.plist" >/dev/null ||
        show_error "Could not enable the macOS appearance for the game title bar."
fi

chmod u+x "$NATIVE_BIN" "$APP_PATH/Contents/MacOS/python" 2>/dev/null || true
cd "$GAME_DIR"
# LaunchServices changes the app's working directory to /. Ren'Py expects to
# find the adjacent game/ directory, so execute the bundle binary from GAME_DIR.
exec /usr/bin/arch -x86_64 "$NATIVE_BIN" "$@"
