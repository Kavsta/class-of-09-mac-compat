#!/bin/sh

# Run the Windows build through Portnaut's Wine/DXMT runtime in its own prefix.

set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
GAME_DIR="$ROOT_DIR/Class of '09 The Flip Side"
GAME_SCRIPT="$GAME_DIR/game/script.rpyc"
WINDOWS_EXE="$GAME_DIR/C09FS.exe"
WINDOWS_EXE_NAME=${WINDOWS_EXE##*/}
PORTNAUT_ROOT="$HOME/Library/Application Support/Portnaut"
WINE_PREFIX="$HOME/Library/Application Support/Class of 09 Mac/Flip Side WinePrefix"

show_error() {
    printf '\n%s\n' "$1" >&2
    if [ -x /usr/bin/osascript ]; then
        /usr/bin/osascript -e 'display dialog "Class of 09: The Flip Side could not start. See the Terminal window for details." with title "Class of 09: The Flip Side" buttons {"OK"} default button "OK"' >/dev/null 2>&1 || true
    fi
    exit 1
}

if [ ! -d "$GAME_DIR" ]; then
    show_error "Could not find the game folder named Class of '09 The Flip Side next to this launcher."
fi

if [ ! -s "$GAME_SCRIPT" ] ||
    [ ! -s "$WINDOWS_EXE" ] ||
    [ ! -s "$GAME_DIR/renpy/bootstrap.pyo" ] ||
    [ ! -s "$GAME_DIR/renpy/common/00start.rpyc" ] ||
    [ ! -s "$GAME_DIR/lib/py2-windows-x86_64/python.exe" ] ||
    [ ! -s "$GAME_DIR/lib/py2-windows-x86_64/librenpython.dll" ]; then
    show_error "The 64-bit Windows build or its Ren'Py files are missing. Re-extract the complete game folder."
fi

PORTNAUT_RUNTIME=""
for candidate in "$PORTNAUT_ROOT"/Runtimes/*; do
    if [ -x "$candidate/engine/bin/wine" ] &&
        [ -x "$candidate/engine/bin/wineserver" ] &&
        [ -s "$candidate/Libraries/libinotify.0.dylib" ]; then
        PORTNAUT_RUNTIME="$candidate"
        break
    fi
done

if [ -z "$PORTNAUT_RUNTIME" ]; then
    show_error "Open Portnaut and choose Prepare Portnaut to install its Wine runtime first."
fi

WINE_ENGINE="$PORTNAUT_RUNTIME/engine"
GSTREAMER="$PORTNAUT_RUNTIME/Libraries/GStreamer.framework/Versions/1.0"
PORTNAUT_RENDERER="wined3d"
if [ -s "$PORTNAUT_ROOT/library.json" ]; then
    DETECTED_RENDERER=$(/usr/bin/awk -F '"' '
        /"id" *: *"class-of-09"/ { found_game = 1 }
        found_game && /"renderer" *:/ { print $4; exit }
    ' "$PORTNAUT_ROOT/library.json")
    case "$DETECTED_RENDERER" in
        dxmt|d3dmetal|dxvk|wined3d) PORTNAUT_RENDERER="$DETECTED_RENDERER" ;;
    esac
fi

PORTNAUT_WINE="$WINE_ENGINE/bin/wine"
PORTNAUT_PATH="$WINE_ENGINE/bin"
PORTNAUT_RENDERER_DLL_PATH=""
PORTNAUT_RENDERER_UNIX_PATH=""
if [ "$PORTNAUT_RENDERER" != "wined3d" ]; then
    PORTNAUT_RENDERER_DIR="$PORTNAUT_RUNTIME/renderers/$PORTNAUT_RENDERER"
    if [ -x "$PORTNAUT_RENDERER_DIR/bin/wine" ] && [ -d "$PORTNAUT_RENDERER_DIR/lib/wine" ]; then
        PORTNAUT_WINE="$PORTNAUT_RENDERER_DIR/bin/wine"
        PORTNAUT_PATH="$PORTNAUT_RENDERER_DIR/bin:$WINE_ENGINE/bin"
        PORTNAUT_RENDERER_DLL_PATH="$PORTNAUT_RENDERER_DIR/lib/wine"
        PORTNAUT_RENDERER_UNIX_PATH="$PORTNAUT_RENDERER_DIR/lib/wine/x86_64-unix"
    else
        PORTNAUT_RENDERER="wined3d"
    fi
fi

PORTNAUT_DYLD_PATH="$PORTNAUT_RUNTIME/Libraries:$GSTREAMER/lib"
if [ -n "$PORTNAUT_RENDERER_UNIX_PATH" ]; then
    PORTNAUT_DYLD_PATH="$PORTNAUT_DYLD_PATH:$PORTNAUT_RENDERER_UNIX_PATH"
fi
PORTNAUT_DYLD_PATH="$PORTNAUT_DYLD_PATH:$WINE_ENGINE/lib:$WINE_ENGINE/lib/wine/x86_64-unix:/usr/lib"

# Keep this title's Wine registry and Ren'Py saves separate from the first game.
PORTNAUT_GAME_DIR="$WINE_PREFIX/drive_c/Program Files/Class of 09 The Flip Side"
if [ ! -s "$PORTNAUT_GAME_DIR/$WINDOWS_EXE_NAME" ]; then
    mkdir -p "$WINE_PREFIX/drive_c/Program Files"
    /usr/bin/ditto "$GAME_DIR" "$PORTNAUT_GAME_DIR"
fi
if [ -s "$GAME_DIR/game/mac_windowed.rpy" ]; then
    mkdir -p "$PORTNAUT_GAME_DIR/game"
    /usr/bin/ditto "$GAME_DIR/game/mac_windowed.rpy" "$PORTNAUT_GAME_DIR/game/mac_windowed.rpy"
fi

mkdir -p "$WINE_PREFIX"
cd "$(dirname -- "$PORTNAUT_GAME_DIR/$WINDOWS_EXE_NAME")"
exec env \
    PATH="$PORTNAUT_PATH:/usr/bin:/bin:/usr/sbin:/sbin" \
    WINEPREFIX="$WINE_PREFIX" \
    WINEARCH=win64 \
    WINEDEBUG='-all,err+all' \
    WINE_SIMULATE_WRITECOPY=1 \
    WINEMSYNC=1 \
    WINEDLLPATH_PREPEND="$PORTNAUT_RENDERER_DLL_PATH" \
    DXMT_ALLOW_CROSS_PROCESS_SWAPCHAIN=1 \
    DYLD_FALLBACK_LIBRARY_PATH="$PORTNAUT_DYLD_PATH" \
    DYLD_FALLBACK_FRAMEWORK_PATH="$PORTNAUT_RUNTIME/Libraries" \
    GST_PLUGIN_SYSTEM_PATH_1_0="$GSTREAMER/lib/gstreamer-1.0" \
    GST_PLUGIN_SCANNER_1_0="$GSTREAMER/libexec/gstreamer-1.0/gst-plugin-scanner" \
    GST_REGISTRY_1_0="$PORTNAUT_ROOT/Downloads/gstreamer-registry.bin" \
    "$PORTNAUT_WINE" "$PORTNAUT_GAME_DIR/$WINDOWS_EXE_NAME" "$@"
