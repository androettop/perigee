#!/usr/bin/env bash
# claude.sh usage        the plan and its limits, or "missing" or "logged-out"
# claude.sh waiting      the open sessions that wait for the user or have just finished, as a JSON array, every 3 seconds
# claude.sh focus <pid>  go to the window of a session
# claude.sh named <name> go to the window of the session with that name; fails if there is none
# claude.sh show [app]   go to a session that waits, the window of the desktop app or any session; fails if there is none
PATH="$HOME/.local/bin:$PATH"
shopt -s nullglob
exec </dev/null # with no sessions, jq and grep would wait for the keyboard
dir=${CLAUDE_CONFIG_DIR:-$HOME/.claude}/sessions

# The fields of /proc/<pid>/stat after the program's name, which may have spaces: 1 is the parent, 19 the start time
stat() { local line; read -r line 2>/dev/null < "/proc/$1/stat" && read -ra fields <<< "${line##*) }"; }

if [ "$1" = usage ]; then
  command -v claude >/dev/null || { echo missing; exit; }
  # An empty folder and no MCP servers make it start faster and leave no saved session
  empty=${XDG_RUNTIME_DIR:-/tmp}/perigee-claude
  mkdir -p "$empty" && cd "$empty" || exit
  account=$(timeout 10 claude auth status </dev/null 2>/dev/null)
  case $account in *'"loggedIn": false'*) echo logged-out; exit ;; esac
  echo "Plan: $(jq -r '.planTier // .subscriptionType // ""' <<< "$account" 2>/dev/null)"
  exec timeout 30 claude -p /usage --no-session-persistence --strict-mcp-config </dev/null 2>/dev/null
fi

go() { # the address of a window
  [ -n "$1" ] && hyprctl dispatch "hl.dsp.focus({ window = \"address:$1\" })" >/dev/null
}
window() { # the address of the window of a session, by its pid
  local pid=$1 pids=() name
  while [ "${pid:-0}" -gt 1 ] && stat "$pid"; do pids+=("$pid"); pid=${fields[1]}; done
  name=$(jq -r '.name // ""' "$dir/$1.json")
  # One terminal process can have several windows: the title tells them apart
  hyprctl clients -j | jq -r --arg name "$name" --arg pids "${pids[*]}" '
    ($pids | split(" ") | map(tonumber)) as $p
    | (map(select(.pid as $x | $p | index($x)))) as $own
    | (($own | map(select($name != "" and (.title | contains($name))))) + $own)[0].address // empty'
}
focus() { go "$(window "$1")"; }
sessions() { # the pids of the open ones: with "waiting" the longest wait first, otherwise the latest used first
  jq -rs --arg only "${1:-}" '(if $only == "" then sort_by(-(.statusUpdatedAt // 0)) else map(select(.status == $only)) | sort_by(.statusUpdatedAt // 0) end)[]
    | "\(.pid) \(.procStart // "")"' "$dir"/*.json 2>/dev/null | while read -r pid start; do
    # A session that died leaves its file behind
    stat "$pid" && [ "${start:-${fields[19]}}" = "${fields[19]}" ] && echo "$pid"
  done
}

if [ "$1" = focus ]; then
  focus "$2"
  exit
fi
if [ "$1" = named ]; then
  for pid in $(sessions); do
    [ "$(jq -r '.name // ""' "$dir/$pid.json")" = "$2" ] && focus "$pid" && exit
  done
  exit 1
fi
if [ "$1" = show ]; then
  for pid in $(sessions waiting); do focus "$pid" && exit; done
  go "$(hyprctl clients -j | jq -r --arg app "$2" '[.[] | select($app != "" and .class == $app)] | sort_by(.focusHistoryID)[0].address // empty')" && exit
  for pid in $(sessions); do focus "$pid" && exit; done
  exit 1
fi

declare -A before finished # by pid: when it last changed, and the window of those that ended their turn since this started
while :; do
  files=("$dir"/*.json) list=() windows={}
  if [ ${#files[@]} -gt 0 ]; then
    while read -r pid status since; do
      if [ "$status" != idle ]; then
        unset "finished[$pid]"
      elif [ -n "${before[$pid]}" ] && [ "${before[$pid]}" != "$since" ]; then
        finished[$pid]=$(window "$pid")
      fi
      before[$pid]=$since
      [ "$status" = waiting ] || [ -n "${finished[$pid]}" ] || continue
      list+=("$pid")
    done < <(jq -r 'select((.kind // "interactive") == "interactive") | "\(.pid) \(.status) \(.statusUpdatedAt // 0)"' "${files[@]}" 2>/dev/null)
  fi
  waiting=()
  if [ ${#list[@]} -gt 0 ]; then
    for pid in $(sessions); do [[ " ${list[*]} " != *" $pid "* ]] || waiting+=("$dir/$pid.json"); done
    windows=$(for pid in "${!finished[@]}"; do echo "$pid ${finished[$pid]}"; done | jq -Rnc '[inputs | split(" ") | { (.[0]): .[1] }] | add // {}')
  fi
  if [ ${#waiting[@]} -gt 0 ]; then
    jq -sc --argjson windows "$windows" 'map({ pid, name: (.name // (.cwd | split("/") | last)), since: (.statusUpdatedAt // 0),
      reason: (if .status == "waiting" then .waitingFor // "" else "finished" end), window: ($windows[.pid | tostring] // "") }) | sort_by(.since)' "${waiting[@]}" 2>/dev/null
  else
    echo '[]'
  fi || exit
  sleep 3
done
