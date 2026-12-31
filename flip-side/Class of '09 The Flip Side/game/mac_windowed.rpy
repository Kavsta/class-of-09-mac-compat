# Start the native Mac build in a resizable window with macOS title-bar controls.

init 999 python:
    config.default_fullscreen = False
    config.keymap['toggle_skip'] = []

init 2000 python:
    # Apply a clean windowed start while preserving an already-resized window.
    if _preferences.fullscreen or _preferences.physical_size is None:
        _preferences.physical_size = (1280, 720)

    _preferences.fullscreen = False
