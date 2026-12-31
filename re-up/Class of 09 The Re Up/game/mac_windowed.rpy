# Start the native Mac build in a resizable window so macOS shows its title bar
# and traffic-light controls. Ren'Py's virtual resolution remains unchanged.

init 999 python:
    config.default_fullscreen = False
    config.keymap['toggle_skip'] = []

init 2000 python:
    # Apply this on each launch because the bundled game defaults to fullscreen.
    # Keep a user's chosen window size when one is already saved.
    if _preferences.fullscreen or _preferences.physical_size is None:
        _preferences.physical_size = (1280, 720)

    _preferences.fullscreen = False
