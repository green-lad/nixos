#!/usr/bin/env -S nu

def main [use_active = true] {
  let unit = "window-recording"
  let active = (^systemctl --user is-active $unit | complete)
  let running = ($active.exit_code == 0) and (($active.stdout | str trim) == "active")

  if $running {
    ^systemctl --user stop $unit
    ^niri msg action clear-dynamic-cast-target
  } else {
    let output = $"($env.HOME)/Videos/window-(date now | format date '%Y%m%d-%H%M%S').mp4"
    let id_window = if $use_active {
      ^niri msg --json focused-window
    } else {
      ^niri msg --json pick-window
    }

    let id = (
      $id_window
      | from json
      | get id
      | into string
    )

    if ($id | is-empty) {
      error make {msg: "No focused window to record."}
    }
    print $"id: ($id)"

    ^systemd-run --user --quiet --collect --unit $unit --property=KillSignal=SIGINT --property=TimeoutStopSec=10s gpu-screen-recorder -w portal -restore-portal-session yes -f 60 -o $output
    # NOTE: waiting is necessary since set-dynamic-cast-window does only have an effect if a recorder is running (uncertain if this the approrpriate condition)
    # TODO: don't wait an arbitrary amount
    sleep 200ms
    ^niri msg action set-dynamic-cast-window --id $id
  }
}
