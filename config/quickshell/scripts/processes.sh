#!/usr/bin/env bash
# The three programs that use the most processor and memory, every 2 seconds:
#   cpu|<percentage of the whole processor> <name>|...
#   memory|<MB> <name>|...
# The processes of a program count together.
page=$(getconf PAGESIZE)
sample() {
  head -1 /proc/stat
  cat /proc/[0-9]*/stat 2>/dev/null
  grep -s . /proc/[0-9]*/statm # "/proc/<pid>/statm:<sizes>"
}
before=$(sample)
sleep 0.7
while :; do
  now=$(sample)
  awk -v page="$page" '
    FNR == 1 { file++ }
    /^cpu / { for (i = 2; i <= 9; i++) total[file] += $i; next }
    /^\/proc/ {
      if (file == 2) { split($1, part, /[\/:]/); own[part[3]] = $2 - $3; shared[part[3]] = $3 }
      next
    }
    {
      pid = $1; name = $0; sub(/^[0-9]+ \(/, "", name); sub(/\) [A-Za-z] .*$/, "", name)
      rest = $0; sub(/^.*\) /, "", rest); split(rest, f, " ")
      ticks = f[12] + f[13]
      if (file == 1) { old[pid] = ticks; next }
      names[pid] = name; parent[pid] = f[2]; used[pid] = pid in old ? ticks - old[pid] : 0
    }
    function program(pid,   n) { # the processes of Firefox have names of their own
      while (n++ < 5 && names[pid] ~ /^(Isolated |Web |WebExtensions|Privileged|RDD |Socket Process|Utility Process|file:\/\/|forkserver|Forkserver)/ && parent[pid] in names) pid = parent[pid]
      return names[pid]
    }
    function top(kind, values, scale,   line, n, k, best) {
      line = kind
      for (n = 0; n < 3; n++) {
        best = ""
        for (k in values) if (best == "" || values[k] > values[best]) best = k
        if (best == "" || values[best] * scale < 0.5) break
        line = line "|" sprintf("%d %s", values[best] * scale + 0.5, best); delete values[best]
      }
      print line
    }
    END {
      for (pid in names) { p = program(pid); gsub(/\|/, " ", p); cpu[p] += used[pid]; own_sum[p] += own[pid]; if (shared[pid] > most[p]) most[p] = shared[pid] }
      for (p in own_sum) memory[p] = own_sum[p] + most[p] # what they share counts once
      elapsed = total[2] - total[1]
      top("cpu", cpu, elapsed > 0 ? 100 / elapsed : 0)
      top("memory", memory, page / 1048576)
    }' <(echo "$before") <(echo "$now") || exit
  before=$now
  sleep 2
done
