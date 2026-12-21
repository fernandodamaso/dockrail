# Demo recording

`scripts/demo-record` records short demo clips of the live Hyprland desktop.
It moves the real pointer through a scenario, records the screen with
`gpu-screen-recorder`, and burns a click ring onto each press and release.
Output goes to `/home/admin/Videos/dockrail-demos/` by default.

Requirements: `hyprctl`, `grim`, `ffmpeg`/`ffprobe`, `gpu-screen-recorder`,
and `hypruse` (for `hypruse.wire`). The command needs a Hyprland session.

## Subcommands

Print the capture rectangle for the dock or sidebar:

```bash
scripts/demo-record region --target dock --monitor DP-3
# 1400x162+260+918
```

Save a PNG of a region with a 100px grid labelled in global coordinates,
for picking scenario coordinates:

```bash
scripts/demo-record shot --target dock --monitor DP-3 --out /home/admin/Videos/dockrail-demos/dock-grid.png
scripts/demo-record shot --region 1400x162+260+918 --out /home/admin/Videos/dockrail-demos/grid.png
```

Record a scenario (this moves the mouse):

```bash
scripts/demo-record run scripts/demo/drag-window-to-workspace.json
scripts/demo-record run scripts/demo/drag-window-to-workspace.json --no-ring --gif
scripts/demo-record run my.json --out /home/admin/Videos/dockrail-demos/clip.mp4
```

Each run writes `NAME-YYYYmmdd-HHMMSS.mp4` (with rings),
`NAME-YYYYmmdd-HHMMSS.raw.mp4` (no rings), `NAME-YYYYmmdd-HHMMSS.events.json`
(button events with times), and with `--gif` `NAME-YYYYmmdd-HHMMSS.gif`.
With `--no-ring` the raw file becomes the `.mp4`. `--out` sets the MP4 path;
if it lacks `.mp4`, the suffix is added and the other files use the same stem.
The run prints a frame pacing check; it warns when a frame gap exceeds 25 ms.

## Scenario format

```json
{
  "name": "drag-window-to-workspace",
  "region": {"target": "dock", "monitor": "DP-3"},
  "cursorSize": 40,
  "cursorTheme": "default",
  "lead": 0.8,
  "tail": 0.8,
  "steps": [
    {"warp": [700, 1042]},
    {"glide": [1045, 1042], "dur": 0.8},
    {"drag": [1045, 1042, 1216, 1036], "dur": 1.1}
  ]
}
```

`region` is either a `WxH+X+Y` string or `{"target": "dock"|"sidebar", "monitor": ..., "width": 1400, "pad": 24}`.
`cursorSize` defaults to 40 and `cursorTheme` to `default` during recording (any theme in /usr/share/icons with cursors, e.g. `catppuccin-macchiato-dark-cursors`); afterwards the cursor size is reset to `XCURSOR_THEME`/`XCURSOR_SIZE` (default `default`/`24`).
`lead` and `tail` are seconds of idle recording before and after the steps.
All coordinates are global logical pixels.

| Step | Meaning |
| --- | --- |
| `{"warp": [x, y]}` | Jump the cursor. Does not produce hover or motion. |
| `{"glide": [x, y], "dur": 0.9}` | Move with eased real motion to x, y. |
| `{"wait": 0.3}` | Pause. |
| `{"press": "left"}` / `{"release": "left"}` | Hold or let go of a button. |
| `{"click": "left"}` | Press, 80 ms, release. |
| `{"scroll": 1, "dur": 0.1}` | One wheel notch, then pause. |
| `{"drag": [x1, y1, x2, y2], "dur": 1.1}` | Glide to x1, y1, press, nudge 15 px, glide to x2, y2 while held, release. Optional `"approach"` sets the first glide (default 0.8 s). |
| `{"mods_down":["ctrl"]} / {"mods_up":["ctrl"]} hold or release modifier keys (released on cleanup too); {"shell": "cmd"}` | Run a shell command and wait for it (setup such as launching a window). |

## Picking coordinates

The dock layout depends on which windows are open, so coordinates in a
scenario are only valid for the layout they were picked on. Run `shot`
right before recording and read x and y from the labels.

## Privacy

The dock is translucent. Whatever sits behind it shows in the clip. Record
on an empty workspace or on the wallpaper so personal windows do not appear.

## Sidebar

`--target sidebar` needs the monitor in sidebar mode (dockrail presentation
mode). Otherwise the `smartdock-sidebar` layer does not exist and the command
stops with an error.

## Tips

- End every scenario with the cursor off the dock. Hover previews can show
  private window titles in the last frames.
- `--region` takes global logical pixels at scale 1. Scaled or rotated
  monitors are untested.

## Gotchas

- Hyprland 0.57 takes Lua dispatch syntax. `hyprctl keyword` does not work,
  and `hyprctl dispatch movecursor X Y` is a syntax error. The script warps
  with `hl.dsp.cursor.move({x=..,y=..})` and checks for `ok`.
- A warp is not pointer motion. Hover and drag only respond to the relative
  motion that `glide` and `drag` send.
- The hardware cursor is captured. Its size comes from `cursorSize`.
- `run` moves the real mouse and presses buttons. Keep hands off the mouse
  while it runs. Ctrl-C releases any held button and restores the cursor.
- Temporary files (grid screenshot scratch, ring PNGs, GIF palette, recorder
  log) go under `/var/tmp/dockrail-demo/`, not `/tmp`.
