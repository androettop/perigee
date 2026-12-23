#!/usr/bin/env bash
# claude.sh usage        the plan and its limits, or "missing" or "logged-out"
# claude.sh waiting      the open sessions that wait for the user, as a JSON array, every 3 seconds
# claude.sh focus <pid>  go to the window of a session
PATH="$HOME/.local/bin:$PATH"
shopt -s nullglob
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

if [ "$1" = focus ]; then
  pid=$2 pids=()
  while [ "${pid:-0}" -gt 1 ] && stat "$pid"; do pids+=("$pid"); pid=${fields[1]}; done
  name=$(jq -r '.name // ""' "$dir/$2.json")
  # One terminal process can have several windows: the title tells them apart
  address=$(hyprctl clients -j | jq -r --arg name "$name" --arg pids "${pids[*]}" '
    ($pids | split(" ") | map(tonumber)) as $p
    | (map(select(.pid as $x | $p | index($x)))) as $own
    | (($own | map(select($name != "" and (.title | contains($name))))) + $own)[0].address // empty')
  [ -z "$address" ] || hyprctl dispatch "hl.dsp.focus({ window = \"address:$address\" })"
  exit
fi

while :; do
  waiting=()
  for file in "$dir"/*.json; do
    grep -qsE '"status": ?"waiting"' "$file" || continue
    # A session that died leaves its file behind
    IFS='|' read -r pid start < <(jq -r '"\(.pid)|\(.procStart // "")"' "$file" 2>/dev/null)
    stat "$pid" && [ "${start:-${fields[19]}}" = "${fields[19]}" ] && waiting+=("$file")
  done
  if [ ${#waiting[@]} -gt 0 ]; then
    jq -sc 'map({ pid, name: (.name // (.cwd | split("/") | last)), since: (.statusUpdatedAt // 0), reason: (.waitingFor // "") }) | sort_by(.since)' "${waiting[@]}" 2>/dev/null
  else
    echo '[]'
  fi || exit
  sleep 3
done
