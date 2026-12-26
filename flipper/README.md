# Flipper Zero BadUSB payloads

## `export_photos_macos.txt` — SD card photo export (macOS)

A convenience/backup macro. Plug the Flipper into **your own Mac** with the
microSD card mounted; the payload opens Terminal and copies every photo, raw
file, and clip off the card into a timestamped folder, keeping the card's
folder layout:

```
~/Pictures/SDCardExport/<YYYYMMDD-HHMMSS>/DCIM/...
```

### Install & run

1. Copy `export_photos_macos.txt` into the Flipper's `SD Card/badusb/` folder
   (qFlipper, or the Flipper mounted as mass storage).
2. On the Flipper: **Apps → USB → Bad USB**, select the payload.
3. Insert the microSD card into the Mac so it mounts under `/Volumes/`.
4. Plug the Flipper into the Mac and press the Flipper's button to run.

### How it works

- `ID 05ac:0263 …` makes the Flipper enumerate as an Apple keyboard, so macOS
  skips the **Keyboard Setup Assistant** dialog that otherwise stalls the run.
- `GUI SPACE` opens Spotlight; it types `Terminal` + Enter to launch a shell.
- The injected command picks the source card, then uses
  `find … -print0 | cpio -pdm0` to copy matched files (case-insensitive
  extensions) into the destination, preserving directory structure, and opens
  the result folder in Finder.

### Picking the card

By default it auto-selects the **most recently mounted** external volume under
`/Volumes` (skipping the system disk). If you have several drives attached,
pin the card explicitly by editing the `CARD=""` value in the payload, e.g.
`CARD="EOS_DIGITAL"` or `CARD="UNTITLED"`.

### Caveats

- **US keyboard layout required.** The injected command contains
  `/ " ( ) | ~`, which only type correctly when the Mac's active layout
  matches the one the Flipper emulates (US). A different layout mangles the
  command.
- Extensions copied: jpg jpeg png heic heif gif bmp tif tiff webp raw cr2 cr3
  nef arw orf rw2 raf dng mov mp4. Add more in the `find` expression if needed.
- The `05ac:0263` VID/PID is a common Apple keyboard id; if the setup dialog
  still appears on your macOS version, try another Apple keyboard id.
- Timings (`DELAY`) assume a reasonably quick Mac. If Terminal hasn't launched
  before typing starts, raise the `DELAY 2500` after the Spotlight step.

The copy pipeline (the command the payload types) was tested against a mock
card: mixed-case extensions matched, non-image files and `.DS_Store` were
skipped, and the `DCIM/...` tree was preserved.

## `import_to_apple_photos_macos.txt` — SD card into a Photos album (macOS)

Same card-to-Mac flow, but instead of copying to a folder it imports the media
straight into the **Apple Photos** library, into an album named `y2k pics`
(created if it doesn't exist).

### Install & run

Identical to the payload above (drop it in `SD Card/badusb/`, mount the card,
run from **Apps → USB → Bad USB**). On the **first run** macOS shows a one-time
*"Terminal wants to control Photos"* automation prompt — approve it and re-run;
a keystroke payload can't click that dialog itself.

### How it works

- Opens Terminal, writes a short helper script via a single-quoted heredoc, and
  runs it.
- The script finds all media on the card, then builds an AppleScript that makes
  the `y2k pics` album if missing and imports the files into it with `osascript`.

### Duplicate handling

- **Source-side (guaranteed):** files with identical content (same SHA-256) are
  collapsed to one before import, so the same shot in two folders is sent once.
- **Library-side (best-effort):** Photos' own import duplicate check (on by
  default) skips images already in the library, so re-running doesn't pile up
  copies. This part's behavior can vary by macOS version.

### Caveats

- **US keyboard layout required**, same as above (the typed commands add
  `$ { } '` to the mix).
- Card selection works exactly like the folder payload (`CARD=""` auto-picks the
  most recently mounted external volume; set it to pin one).
- Same extension list as the folder payload.

The shell half was tested against a mock card: byte-identical files collapsed to
one, non-media and `.DS_Store` skipped, an empty card exits cleanly, and the
generated AppleScript is well-formed. The `osascript` import into a real Photos
library was not exercised.
