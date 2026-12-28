# Class of '09 macOS launch helpers

Launch scripts and small Ren'Py patches for running personal copies of *Class of '09* and *The Re-Up* on macOS. The game files are not part of this repository.

## Files

- `class-of-09/` has the Portnaut/Wine launcher and the small patch that prevents Tab from toggling skip while switching apps.
- `re-up/` has the native macOS launcher and the patch that starts the game in a resizable window with the macOS title bar.

## First game

1. Put your complete game folder at `class-of-09/Class of '09/`.
2. Copy `class-of-09/Class of '09/game/mac_compat.rpy` back into the game's `game/` folder after copying the files.
3. Prepare Portnaut and its Wine runtime once. The launcher follows the renderer selected for the `class-of-09` bottle.
4. Double-click `class-of-09/Launch Class of 09.command`.

The existing launcher keeps Ren'Py saves in the Portnaut bottle. Its fallback prefix is under `~/Library/Application Support/Class of 09 Mac/WinePrefix`.

## The Re-Up

1. Put the complete game folder at `re-up/Class of 09 The Re Up/`.
2. Copy `re-up/Class of 09 The Re Up/game/mac_windowed.rpy` back into the game's `game/` folder after copying the files.
3. Keep the supplied `C09RU.app` bundle in that game folder. The launcher starts its x86_64 Mac build through Rosetta from the correct working directory.
4. Double-click `re-up/Launch Class of 09 The Re-Up.command`.

The launcher applies the macOS appearance setting to the app's `Info.plist`. Ren'Py starts at 1280×720, remains resizable, and keeps the game's 1920×1080 virtual layout.

## Repository contents

`.gitignore` excludes game files and save data from both expected game directories. Keep those files on your own machine or server storage and use this repository for the launchers and compatibility patches only.
