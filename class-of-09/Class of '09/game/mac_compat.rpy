# Avoid a Tab key event toggling Ren'Py skip while switching Mac apps.
init 999 python:
    config.keymap['toggle_skip'] = []
