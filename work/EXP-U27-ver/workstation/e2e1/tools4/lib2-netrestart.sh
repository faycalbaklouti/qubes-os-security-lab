
# what a restart of qubes-network does while qubes-firewall was stopped by hand, and what starting the firewall then does
f2_netrestart() {
  RUN=$1; rm -rf "$R/$RUN"; mkdir -p $R/$RUN
  env_record
  start_capture; start_probe
  f2_state 0-normal
  ev "0 normal: both services up"; sleep 8
  ev "1 systemctl stop qubes-firewall (stopped by hand)"
  vm $FW "systemctl stop qubes-firewall; sleep 1"; f2_state 1-stopped; sleep 6
  ev "2 systemctl restart qubes-network while qubes-firewall is stopped"
  vm $FW "systemctl restart qubes-network; echo rc=\$?; sleep 1" > $R/$RUN/restart-network.txt 2>&1; f2_state 2-network-restarted; sleep 8
  ev "3 systemctl start qubes-firewall"
  vm $FW "systemctl start qubes-firewall; echo rc=\$?; sleep 1" > $R/$RUN/start-firewall.txt 2>&1; f2_state 3a-firewall-started; sleep 9; f2_state 3b-ten-seconds-later; sleep 4
  ev "observation end"
  vm $FW "systemctl reset-failed qubes-network 2>/dev/null; systemctl start qubes-network; true"
  f2_state restored
  stop2
  ev "collected"
}
