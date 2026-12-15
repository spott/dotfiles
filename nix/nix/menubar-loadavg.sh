#!/usr/bin/env bash
# <swiftbar.type>streamable</swiftbar.type>
# <swiftbar.hideAbout>true</swiftbar.hideAbout>
# <swiftbar.hideRunInTerminal>true</swiftbar.hideRunInTerminal>
# <swiftbar.hideLastUpdated>true</swiftbar.hideLastUpdated>
# <swiftbar.hideDisablePlugin>true</swiftbar.hideDisablePlugin>
#
# Load average (as in `top` / `uptime`) as a menu bar sparkline, for SwiftBar.
# Streams one frame every LOADAVG_INTERVAL seconds; each frame starts with ~~~.
#
#   title:    7.80 ▂▃▃▄▅▆▇   (1-minute load and its recent history)
#   dropdown: 1 / 5 / 15 minute averages, core count, graph scale
#
# A full bar means load == core count (every core busy, nothing queued); the
# scale only grows past that while the history holds a higher peak. Color is
# the 1-minute load against the core count: green below 70%, yellow below
# 100%, red at or above. Defaults: a sample every 10s, 20 samples (~3 min).

interval=${LOADAVG_INTERVAL:-10}
width=${LOADAVG_WIDTH:-20}
ncpu=$(/usr/sbin/sysctl -n hw.ncpu)
history=""

while :; do
  # "{ 7.80 6.67 6.42 }"
  read -r _ one five fifteen _ < <(/usr/sbin/sysctl -n vm.loadavg)
  history=$(echo "$history $one" | /usr/bin/awk -v w="$width" '{
    s = (NF > w) ? NF - w + 1 : 1
    for (i = s; i <= NF; i++) printf "%s%s", $i, (i < NF ? " " : "")
  }')

  /usr/bin/awk -v h="$history" -v one="$one" -v five="$five" -v fifteen="$fifteen" -v ncpu="$ncpu" '
    BEGIN {
      split("▁ ▂ ▃ ▄ ▅ ▆ ▇ █", bar, " ")
      n = split(h, v, " ")
      top = ncpu + 0
      for (i = 1; i <= n; i++) if (v[i] + 0 > top) top = v[i] + 0
      spark = ""
      for (i = 1; i <= n; i++) {
        k = int(v[i] / top * 7 + 0.5) + 1
        if (k > 8) k = 8
        spark = spark bar[k]
      }
      r = one / ncpu
      color = (r >= 1.0) ? "#ff453a" : (r >= 0.7) ? "#ffd60a" : "#32d74b"
      print "~~~"
      printf "%.2f %s | font=Menlo size=11 color=%s\n", one, spark, color
      print "---"
      printf "1 min:  %6.2f | font=Menlo\n", one
      printf "5 min:  %6.2f | font=Menlo\n", five
      printf "15 min: %6.2f | font=Menlo\n", fifteen
      print "---"
      printf "%d cores · graph top %.2f | font=Menlo size=11\n", ncpu, top
    }'

  sleep "$interval"
done
