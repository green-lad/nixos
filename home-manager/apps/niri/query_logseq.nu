#!/usr/bin/env -S nu

def query_http_api [search: string] {
  let token = "1"
  let query = $"[
    :find ?uuid ?content
    :where
    [?b :block/uuid ?uuid]
    [?b :block/content ?content]
    [\(clojure.string/includes? ?content \"($search)\"\)]]
  "
  let body = {
    method: "logseq.DB.datascriptQuery",
    args: [$query]
  }

  let response = (http post
    --content-type application/json
    --headers {Authorization: $"Bearer ($token)"}
    http://127.0.0.1:12315/api
    $body)

  $response | to nuon
}

def jump_to_block [uuid: string] {
  let graph = "logseq"
  let url = $"logseq://graph/($graph)?block-id=($uuid)"
  ^xdg-open $url
}

def main [search?: string, fzf_query = false] {
  let value_delimiter = char -i 31
  let entry_delimiter = char -i 0
  if $search != null {
    let result = query_http_api $search
    if $fzf_query {
      return ($result | from nuon | each {|e| $e | str join $value_delimiter } | str join $entry_delimiter)
    } else {
      return ($result)
    }
  }

  let selected = (
    ^fzf
      --no-multi-line
      --scheme history
      #read0 uses (char -i 0), there is no argument to explicitly state a character for line parsing
        #which would be cleaner here, since $entry_delimiter could be anything
      --read0
      --delimiter (char -i 31)
      --layout reverse
      --height 40%
      --with-nth "2.."
      --accept-nth 1
      --preview="{2} | nu-highlight"
      --preview-window='wrap'
      --prompt "Logseq > "
      --bind $"change:reload:nu '($env.CURRENT_FILE)' {q} true"
    | str trim
  )

  if $selected != "" {
    jump_to_block $selected
  }
}
