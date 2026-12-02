#!/usr/bin/env -S nu

let preview =  r##'
  let p = r#####{}#####
  | str replace -a r#''\'''# r#'''#
  | cliphist decode;

  if ($p | describe) == "binary" {
    $p | chafa -f sixel -s $"($env.FZF_PREVIEW_COLUMNS)x($env.FZF_PREVIEW_LINES)"
  } else {
    # TODO: nu-check seems to be broken, it returns true for svg content for example, this causes nu-highlight to be used when the highlight of a different language is wanted
    if ($p | nu-check) {
      $p | nu-highlight
    } else {
      $p | highlight -t Nord
    }
  }
'##

let helix_bind = r##'
  let tmp = mktemp;
  let p = r#####{}#####
    | str replace -a r#''\'''# r#'''#
    | cliphist decode;
  $p | save --force $tmp;
  let befor = open --raw $tmp;
  hx $tmp;
  let after = open --raw $tmp;
  if $befor != $after {
    $after | wl-copy;
  }
  rm -f $tmp;
'##

(
  let list = cliphist list;
  let chosen = ($list
    | fzf
      --layout reverse
      --bind 'ctrl-/:change-preview-window(hidden|)'
      --bind 'ctrl-space:change-preview-window(top,99%|)'
      --bind $"ctrl-e:become\(($helix_bind)\)"
      --preview $preview
      --preview-window='wrap');
  if not ($chosen | is-empty) {
    $chosen | cliphist decode | wl-copy
  }
)
