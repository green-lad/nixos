#!/usr/bin/env -S nu

let lines = open --raw ~/.config/niri/config.kdl | lines
let start = ($lines | enumerate | where item =~ '^\s*binds\s*\{' | first | get index)

(
  $lines
  | skip ($start + 1)
  | take until {|line| $line =~ '^\s*\}$'}
  | parse -r '^\s*(?<key>\S+).*?\{(?<action>.*); }'
  | select key action
  | to csv -s (char -i 31) -n
  | fzf
    --delimiter (char -i 31)
    --layout reverse
)
