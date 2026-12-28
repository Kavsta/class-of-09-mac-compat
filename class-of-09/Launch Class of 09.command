#!/bin/sh

# Launches the Windows Ren'Py build through Wine on macOS.
# The game data remains in the adjacent "Class of '09" folder.

set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
GAME_DIR="$ROOT_DIR/Class of '09"
APP_PATH="$GAME_DIR/Class_Of_09.app"
NATIVE_BIN="$APP_PATH/Contents/MacOS/Class_Of_09"
GAME_SCRIPT="$GAME_DIR/game/script.rpyc"
WINE_EXE="$GAME_DIR/Class_Of_09.exe"
WINE_PREFIX="$HOME/Library/Application Support/Class of 09 Mac/WinePrefix"
PORTNAUT_ROOT="$HOME/Library/Application Support/Portnaut"

show_error() {
    printf '\n%s\n' "$1" >&2
    if [ -x /usr/bin/osascript ]; then
        /usr/bin/osascript -e 'display dialog "Class of 09 could not start. See the Terminal window for details." with title "Class of 09" buttons {"OK"} default button "OK"' >/dev/null 2>&1 || true
    fi
    exit 1
}

if [ ! -d "$GAME_DIR" ]; then
    show_error "Could not find the game folder named Class of '09 next to this launcher."
fi

if [ ! -s "$GAME_SCRIPT" ] || [ ! -s "$GAME_DIR/renpy/bootstrap.pyo" ] || [ ! -s "$GAME_DIR/renpy/common/00start.rpyc" ]; then
    show_error "The game script or Ren'Py runtime is missing or empty. Re-extract the complete game folder."
fi

if [ -s "$APP_PATH/Contents/Info.plist" ] &&
    [ -s "$NATIVE_BIN" ] &&
    [ -s "$APP_PATH/Contents/MacOS/librenpython.dylib" ] &&
    [ -s "$APP_PATH/Contents/MacOS/python" ]; then
    chmod u+x "$NATIVE_BIN" 2>/dev/null || true
    cd "$GAME_DIR"
    exec /usr/bin/open -W "$APP_PATH" --args "$@"
fi

WINDOWS_EXE=""
if [ -s "$WINE_EXE" ] &&
    [ -s "$GAME_DIR/lib/py2-windows-x86_64/python.exe" ] &&
    [ -s "$GAME_DIR/lib/py2-windows-x86_64/librenpython.dll" ]; then
    WINDOWS_EXE="$WINE_EXE"
elif [ -s "$GAME_DIR/Class_Of_09-32.exe" ] &&
    [ -s "$GAME_DIR/lib/py2-windows-i686/python.exe" ] &&
    [ -s "$GAME_DIR/lib/py2-windows-i686/librenpython.dll" ]; then
    WINDOWS_EXE="$GAME_DIR/Class_Of_09-32.exe"
fi

if [ -z "$WINDOWS_EXE" ]; then
    show_error "The Windows executable or its Ren'Py runtime files are missing. Re-extract the complete game folder."
fi
WINDOWS_EXE_NAME=${WINDOWS_EXE##*/}

# Portnaut provides the Apple Silicon Wine runtime and its multimedia libraries.
# Discover the runtime directory so future Portnaut component updates keep working.
PORTNAUT_RUNTIME=""
for candidate in "$PORTNAUT_ROOT"/Runtimes/*; do
    if [ -x "$candidate/engine/bin/wine" ] &&
        [ -x "$candidate/engine/bin/wineserver" ] &&
        [ -s "$candidate/Libraries/libinotify.0.dylib" ]; then
        PORTNAUT_RUNTIME="$candidate"
        break
    fi
done

if [ -n "$PORTNAUT_RUNTIME" ]; then
    WINE_ENGINE="$PORTNAUT_RUNTIME/engine"
    GSTREAMER="$PORTNAUT_RUNTIME/Libraries/GStreamer.framework/Versions/1.0"

    # Follow the renderer selected for this bottle in Portnaut.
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

    # Use the Portnaut bottle already created for this game when available.
    PORTNAUT_BOTTLE="$PORTNAUT_ROOT/Bottles/class-of-09"
    if [ -d "$PORTNAUT_BOTTLE/drive_c" ]; then
        PORTNAUT_GAME_DIR="$PORTNAUT_BOTTLE/drive_c/Program Files/Class of 09"
        if [ ! -s "$PORTNAUT_GAME_DIR/$WINDOWS_EXE_NAME" ]; then
            mkdir -p "$PORTNAUT_BOTTLE/drive_c/Program Files"
            /usr/bin/ditto "$GAME_DIR" "$PORTNAUT_GAME_DIR"
        fi
        if [ -s "$GAME_DIR/game/mac_compat.rpy" ]; then
            mkdir -p "$PORTNAUT_GAME_DIR/game"
            /usr/bin/ditto "$GAME_DIR/game/mac_compat.rpy" "$PORTNAUT_GAME_DIR/game/mac_compat.rpy"
        fi
        WINDOWS_EXE="$PORTNAUT_GAME_DIR/$WINDOWS_EXE_NAME"
        WINE_PREFIX="$PORTNAUT_BOTTLE"
    fi

    mkdir -p "$WINE_PREFIX"
    cd "$(dirname -- "$WINDOWS_EXE")"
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
        "$PORTNAUT_WINE" "$WINDOWS_EXE" "$@"
fi

WINE_BIN=""
if command -v wine >/dev/null 2>&1; then
    WINE_BIN=$(command -v wine)
elif command -v wine64 >/dev/null 2>&1; then
    WINE_BIN=$(command -v wine64)
fi

if [ -n "$WINE_BIN" ]; then
    mkdir -p "$WINE_PREFIX"
    cd "$GAME_DIR"
    exec env WINEPREFIX="$WINE_PREFIX" WINEARCH=win64 "$WINE_BIN" "$WINDOWS_EXE" "$@"
fi

show_error "Wine is not installed or prepared. Open Portnaut, choose Prepare Portnaut, then run this launcher again. The Wine prefix and saves will be kept under ~/Library/Application Support/Class of 09 Mac."
