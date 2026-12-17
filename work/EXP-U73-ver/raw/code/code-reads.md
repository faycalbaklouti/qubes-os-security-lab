# Decisive code read by EXP-U73-ver (upstream heads of 17 Dec 2026, equal to live GitHub)

### Kicksecure_sdwdate@8bc75a5fcfb5 usr/libexec/sdwdate/suspend-pre:54-84

```
   54  output_cmd_func "INFO - Checking if sdwdate systemd unit is running..."
   55  if systemctl --no-pager status sdwdate >/dev/null ; then
   56     output_cmd_func "INFO - Yes, sdwdate is running."
   57  
   58     output_cmd_func "INFO - Creating /run/sdwdate/sdwdate_was_running.status..."
   59     touch -- /run/sdwdate/sdwdate_was_running.status
   60     output_cmd_func "INFO - Done, created /run/sdwdate/sdwdate_was_running.status."
   61  
   62     output_cmd_func "INFO - Stopping sdwdate..."
   63     systemctl --no-pager stop sdwdate
   64     output_cmd_func "INFO - Done, stopped sdwdate."
   65  
   66     output_cmd_func "INFO - Deleting /run/sdwdate/first_success..."
   67     safe-rm --force -- /run/sdwdate/first_success
   68     output_cmd_func "INFO - Done, deleted /run/sdwdate/first_success."
   69  
   70     output_cmd_func "INFO - Deleting /run/sdwdate/success..."
   71     safe-rm --force -- /run/sdwdate/success
   72     output_cmd_func "INFO - Done, deleted /run/sdwdate/success."
   73  
   74     if has whonix_firewall ; then
   75        ## Whonix firewall timesync-fail-closed mode
   76        output_cmd_func "INFO - Entering Whonix firewall timesync-fail-closed mode."
   77        firewall_mode="timesync-fail-closed" whonix_firewall
   78        output_cmd_func "INFO - Done, entered Whonix firewall timesync-fail-closed mode."
   79     else
   80        true "$0 INFO: Whonix firewall not installed, probably running outside of Whonix."
   81     fi
   82  else
   83     output_cmd_func "INFO - sdwdate was not running, no need to stop it."
   84  fi
```

### Whonix_whonix-firewall@919cbd6973ba usr/libexec/whonix-firewall/firewall-common:194-216

```
  194  source_config_folder() {
  195    shopt -s nullglob
  196    local i
  197    for i in \
  198      /etc/whonix_firewall.d/*.conf \
  199      /usr/local/etc/whonix_firewall.d/*.conf; do
  200      bash_n_exit_code="0"
  201      bash_n_output="$(bash -n "${i}" 2>&1)" || {
  202        bash_n_exit_code="$?"
  203        true
  204      }
  205      if [ ! "${bash_n_exit_code}" = "0" ]; then
  206        output_cmd "ERROR: Invalid config file: ${i}
  207     bash_n_exit_code: ${bash_n_exit_code}
  208     bash_n_output:
  209     ${bash_n_output}" >&2
  210        exit 1
  211      fi
  212      # shellcheck disable=SC1090
  213      source "${i}"
  214    done
  215    shopt -u nullglob
  216  }
```

### Whonix_whonix-firewall@919cbd6973ba usr/libexec/whonix-firewall/firewall-common:274-316

```
  274  firewall_mode_detection() {
  275    ## firewall_mode: user configuration setting.
  276    ##   "full" (default) - Full network access.
  277    ##   "timesync-fail-closed" - Restrict network until sdwdate succeeds.
  278    ##
  279    ## firewall_mode_cli: --mode CLI override. Takes precedence over config.
  280    ##
  281    ## firewall_mode_detected: internal runtime state determined here.
  282    ##   All firewall rules check this variable, not firewall_mode.
  283  
  284    ## CLI --mode takes precedence over config file setting.
  285    if [ -n "${firewall_mode_cli}" ]; then
  286      firewall_mode="${firewall_mode_cli}"
  287    fi
  288  
  289    if [ "${firewall_mode}" = "timesync-fail-closed" ]; then
  290      ## User opted in to timesync-fail-closed mode.
  291      ## Detect actual runtime state based on sdwdate status files.
  292      if [ -e /run/sdwdate/first_success ]; then
  293        firewall_mode_detected=full
  294        output_cmd "OK: (/run/sdwdate/first_success exists.)"
  295      elif [ -e /run/sdwdate/success ]; then
  296        firewall_mode_detected=full
  297        output_cmd "OK: (/run/sdwdate/success exists.)"
  298      else
  299        ## sdwdate has not yet succeeded.
  300        firewall_mode_detected=timesync-fail-closed
  301      fi
  302    elif [ "${firewall_mode}" = "full" ]; then
  303      firewall_mode_detected=full
  304    else
  305      output_cmd "ERROR: firewall_mode must be 'full' or 'timesync-fail-closed', got '${firewall_mode}'."
  306      error_handler
  307    fi
  308  
  309    if [ "${firewall_mode_detected}" = "timesync-fail-closed" ]; then
  310      output_cmd "OK: Running in timesync-fail-closed mode."
  311      output_cmd "OK: (Only local Tor control port connections and torified sdwdate allowed.)"
  312    else
  313      output_cmd "OK: Running in full mode."
  314      output_cmd "OK: (Full torified network access allowed.)"
  315    fi
  316  }
```

### Whonix_whonix-firewall@919cbd6973ba usr/bin/whonix-gateway-firewall:494-505

```
  494    init
  495    source_config_folder
  496    variables_defaults
  497    set -f
  498    nft_script_header
  499    firewall_mode_detection
  500    print_variables
  501    nft_defaults
  502    nft_drop_invalid_incoming_packages
  503    qubes
  504    nft_input_rules
  505    nft_input_defaults
```

### Whonix_whonix-firewall@919cbd6973ba etc/whonix_firewall.d/30_whonix_gateway_default.conf:298-305

```
  298  
  299  ## Firewall mode setting.
  300  ## "full" (default): Full network access. timesync-fail-closed is not used.
  301  ## "timesync-fail-closed": Restrict network access until sdwdate succeeds.
  302  ##   Only the sdwdate SOCKS port (9108) and the control port proxy are
  303  ##   allowed. Transitions to full mode automatically after sdwdate succeeds.
  304  ## Can be overridden per invocation with: --mode full
  305  firewall_mode=full
```

### Whonix_whonix-firewall@919cbd6973ba etc/whonix_firewall.d/30_whonix_workstation_default.conf:65-72

```
   65  
   66  ## Firewall mode setting.
   67  ## "full" (default): Full network access. timesync-fail-closed is not used.
   68  ## "timesync-fail-closed": Restrict network access until sdwdate succeeds.
   69  ##   Only the sdwdate SOCKS port (9108) and the control port proxy are
   70  ##   allowed. Transitions to full mode automatically after sdwdate succeeds.
   71  ## Can be overridden per invocation with: --mode full
   72  firewall_mode=full
```

### Kicksecure_helper-scripts@12ff21692665 usr/libexec/helper-scripts/onion-time-pre-script:162-175

```
  162  tor_dormant_status() {
  163     ## sets: tor_dormant_status
  164     check_tor_dormant_status ## tor_bootstrap_check.bsh
  165  
  166     if [ "${tor_dormant_status}" = "0" ]; then
  167        output_cmd "Tor Dormant Result: No, not dormant, good. (tor_dormant_type: '${tor_dormant_type}')"
  168     elif [ "${tor_dormant_status}" = "1" ]; then
  169        output_cmd "Tor Dormant Result: Yes, dormant. (tor_dormant_type: '${tor_dormant_type}') Sending 'SIGNAL active' and 'SIGNAL newnym' to wake up Tor..."
  170        ## https://stackoverflow.com/questions/37135213/check-tor-connection-is-established-before-running-scrapy
  171        run_signal_newnym
  172     else
  173        output_cmd "Tor Dormant Result: Unknown."
  174     fi
  175  }
```

### Kicksecure_helper-scripts@12ff21692665 usr/libexec/helper-scripts/onion-time-pre-script:448-469

```
  448  determine_circuit_confirmed() {
  449     ## Sets circuit_confirmed=1 when a real circuit is confirmed. Gateway:
  450     ## actively build a fresh circuit (non-stale, unlike the sticky
  451     ## status/circuit-established flag). Workstation: onion-grater forbids
  452     ## EXTENDCIRCUIT, and it defers to the gateway, so fall back to the flag.
  453     if [ "${VM}" = "Workstation" ]; then
  454        circuit_confirmed="${tor_circuit_established}"
  455        output_cmd "Circuit confirmation (workstation): status/circuit-established = '${tor_circuit_established}'."
  456        return 0
  457     fi
  458  
  459     check_tor_circuit_built ## tor_bootstrap_check.bsh
  460  
  461     ## Not outputting $tor_circuit_built_output to avoid minor information leak.
  462     if [ "${tor_circuit_built_check_exit_code}" = "0" ]; then
  463        circuit_confirmed="1"
  464        output_cmd "Circuit confirmation: yes"
  465     else
  466        circuit_confirmed="0"
  467        output_cmd "Circuit confirmation: no"
  468     fi
  469  }
```

### Kicksecure_helper-scripts@12ff21692665 usr/libexec/helper-scripts/onion-time-pre-script:494-561

```
  494  
  495     exit_if_tor_not_yet_enabled
  496  
  497     tor_dormant_status
  498  
  499     check_tor_circuit_established_yet
  500  
  501     tor_bootstrap_check
  502  
  503     tor_consensus_time_sanity_check
  504  
  505     connectivity_test
  506  
  507     ## Cannot use this at this point. While seeing the following log:
  508     ##
  509     ## 2021-02-26 14:21:15 - sdwdate - INFO - PREPARATION:
  510     ## 2021-02-26 14:21:15 - sdwdate - INFO - /usr/libexec/helper-scripts/onion-time-pre-script: Start.
  511     ## Within minimum time Sun Jan 17 00:00:00 UTC 2021 and expiration timestamp Tue May 17 10:00:00 UTC 2033.
  512     ## Tor reports: NOTICE BOOTSTRAP PROGRESS=100 TAG=done SUMMARY="Done"
  513     ## Tor circuit: established.
  514     ## Tor Consensus Time Sanity Check: The clock might be too fast. Clock is faster than consensus/valid-until 2021-02-26 01:00:00.
  515     ## Tor already reports circuit established.
  516     ## /usr/libexec/helper-scripts/onion-time-pre-script: END: Exiting with exit_code '0' indicating 'success'.
  517     ## 2021-02-26 14:21:15 - sdwdate - INFO - PREPARATION RESULT: SUCCESS.
  518     ##
  519     ## Tor reporting "circuit established" by itself is not a reliable determination,
  520     ## if onion connections can be established. Some Tor onion connections where still timing out.
  521     ## This happens when turning off Whonix-Gateway for example for one day.
  522     ## Tor still uses the old Tor consensus until it downloads the new Tor consensus.
  523     ## Therefore Tor Consensus Time Sanity Check will show in clock being too fast,
  524     ## which resulted in testing in onion time sources to be mistakenly considered
  525     ## too fast, while these where actually correct.
  526     #exit_success_if_tor_circuit_already_established
  527  
  528     if [ "${timesanitycheck_static_timestamp_based_failed}" = "true" ]; then
  529        anondate_use
  530        ## Time incorrect by a lot. Indicate error.
  531        ## [1] Since anondate_use has its own `exit`, no need to use `exit` here.
  532        ## [2] Do not use `anondate-set` on Whonix-Workstation.
  533        ##     Since sdwdate can establish onion connections irrespective of Whonix-Workstation system clock,
  534        ##     as long as Whonix-Gateway Tor is functional.
  535        #exit_code=1
  536        #exit "$exit_code"
  537     fi
  538  
  539     determine_circuit_confirmed
  540     if circuit_confirmed_backward_proceed; then
  541        ## Tor circuit confirmed; clock within Tor's tolerance.
  542        ## Proceeding so sdwdate can fetch the time and correct it.
  543        output_cmd "Conclusion: Tor already reports circuit confirmed."
  544        exit_code=0
  545        exit "${exit_code}"
  546     fi
  547  
  548     if [ ! "${clock_tor_consensus_check_result:-}" = "ok" ]; then
  549        anondate_use
  550        ## Time incorrect but not by giant amounts.
  551        ## Probably non-fatal issue. Indicate wait.
  552        ## [1]
  553        ## [2]
  554        #exit_code=2
  555        #exit "$exit_code"
  556     fi
  557  
  558     exit_success_if_tor_circuit_already_established
  559  
  560     exit_code=2
  561     exit "${exit_code}"
```

### Whonix_anon-gw-anonymizer-config@d498a4a66076 etc/onion-grater-merger.d/30_whonix-default.yml:15-46

```
   15  - exe-paths:
   16      - '*'
   17    users:
   18      - '*'
   19    hosts:
   20      - '*'
   21    commands:
   22      SIGNAL:
   23        - 'NEWNYM'
   24      GETINFO:
   25        - 'status/circuit-established'
   26        - 'version'
   27        - pattern: 'net/listeners/socks'
   28          response:
   29          - pattern:     '250-net/listeners/socks=".*"'
   30            replacement: '250-net/listeners/socks="127.0.0.1:9150"'
   31        - 'consensus/valid-after'
   32        - 'consensus/valid-until'
   33        - 'consensus/fresh-until'
   34    confs:
   35      __owningcontrollerprocess:
   36    events:
   37      STREAM:
   38        suppress: true
   39      SIGNAL:
   40        suppress: true
   41      CONF_CHANGED:
   42        suppress: true
   43      STATUS_SERVER:
   44        suppress: true
   45      CIRC:
   46        suppress: true
```

### Whonix_anon-gw-anonymizer-config@d498a4a66076 usr/lib/qubes-bind-dirs.d/30_anon-gw-anonymizer-config.conf:1-8

```
    1  ## Copyright (C) 2012 - 2025 ENCRYPTED SUPPORT LLC <email>
    2  ## See the file COPYING for copying conditions.
    3  
    4  ## Tor state files such as Tor consensus.
    5  ## Required for persistent Tor Entry Guards. See also:
    6  ## https://www.whonix.org/wiki/Tor_Entry_Guards
    7  binds+=( '/var/lib/tor' )
```

### Kicksecure_sdwdate@8bc75a5fcfb5 usr/lib/python3/dist-packages/sdwdate/sdwdate.py:190-271

```
  190      def preparation(self):
  191          message = ""
  192          previous_messsage = ""
  193          loop_counter = 0
  194          loop_max = 10000
  195          preparation_sleep_seconds = PREPARATION_SLEEP_MIN_SECONDS
  196          while True:
  197              SDNOTIFY_OBJECT.notify("WATCHDOG=1")
  198              if loop_counter >= loop_max:
  199                  loop_counter = 0
  200              loop_counter += 1
  201              msg = (
  202                       "STATUS=Running sdwdate preparation loop. \
  203                       preparation_sleep_seconds: " +
  204                       str(preparation_sleep_seconds) +
  205                       " iteration: " +
  206                       str(loop_counter) +
  207                       " / " +
  208                       str(loop_max)
  209                    )
  210              SDNOTIFY_OBJECT.notify(msg)
  211  
  212              # Wait a second longer after each failure, between the floor and
  213              # the ceiling. The rationale behind this is to be quick at boot
  214              # time while not stressing the system.
  215              preparation_sleep_seconds = min(
  216                  preparation_sleep_seconds + 1, PREPARATION_SLEEP_MAX_SECONDS)
  217  
  218              preparation_status = subprocess.Popen(
  219                  PREPARATION_PATH, stdout=subprocess.PIPE,
  220                  stderr=subprocess.PIPE)
  221  
  222              stdout, stderr = preparation_status.communicate()
  223              preparation_status.kill()
  224              output_stdout = stdout.decode("UTF-8")
  225              output_stderr = stderr.decode("UTF-8")
  226              joint_message = output_stderr + "\n" + output_stdout
  227  
  228              write_preparation_output(joint_message)
  229  
  230              if preparation_status.returncode == 0:
  231                  LOGGER.info("PREPARATION:")
  232                  message = joint_message.strip()
  233                  LOGGER.info(sanitize_string(message))
  234                  LOGGER.info("PREPARATION RESULT: SUCCESS.")
  235                  LOGGER.info("\n")
  236                  return True
  237  
  238              if joint_message == previous_messsage:
  239                  # No new message. No status changes.
  240                  # Therefore do not reset wait counter and wait
  241                  # preparation_sleep_seconds.
  242                  time.sleep(preparation_sleep_seconds)
  243                  continue
  244  
  245              previous_messsage = joint_message
  246  
  247              LOGGER.info("PREPARATION: running onion-time-pre-script...")
  248              LOGGER.info(sanitize_string(joint_message))
  249  
  250              if preparation_status.returncode == 1:
  251                  icon = "error"
  252                  LOGGER.info("PREPARATION RESULT: onion-time-pre-script detected a known permanent (until the user fixes it) error status. Consider running systemcheck for more information.")
  253              elif preparation_status.returncode == 2:
  254                  icon = "busy"
  255                  LOGGER.info("PREPARATION RESULT: onion-time-pre-script recommended to wait. Consider running systemcheck for more information.")
  256              else:
  257                  icon = "error"
  258                  LOGGER.info("PREPARATION RESULT: onion-time-pre-script detected a unknown permanent (until the user fixes it) error status. Consider running systemcheck for more information.")
  259  
  260              LOGGER.info("\n")
  261              # https://phabricator.whonix.org/T534#15429
  262              main_message = "Preparation not done yet. More more information, \
  263              see: sdwdate-gui -> right click -> Open sdwdate's log"
  264  
  265              write_status(icon, main_message)
  266  
  267              # Different message. Probably progress was made.
  268              # More progress to be expected.
  269              # Therefore drop the wait back to the floor to stay responsive.
  270              preparation_sleep_seconds = PREPARATION_SLEEP_MIN_SECONDS
  271              time.sleep(preparation_sleep_seconds)
```

### Kicksecure_sdwdate@8bc75a5fcfb5 usr/lib/python3/dist-packages/sdwdate/sdwdate.py:819-832

```
  819      def wait_sleep(self):
  820          # If we make the sleep period configurable one day, we need to
  821          # advice the user to also adjust WatchdogSec= in sdwdate's systemd
  822          # unit file.
  823          # minimum sleep time: 60 minutes
  824          sleep_time_minimum_seconds = 60 * 60
  825          # maximum sleep time: 180 minutes
  826          sleep_time_maximum_seconds = 180 * 60
  827  
  828          # self.sleep_time_seconds = randint(
  829          # sleep_time_minimum_seconds, sleep_time_maximum_seconds
  830          # )
  831          values = list(range(sleep_time_minimum_seconds, sleep_time_maximum_seconds))
  832          self.sleep_time_seconds = secrets.choice(values)
```

### QubesOS_qubes-core-admin@fb2b66d8a11b qubes/vm/qubesvm.py:2142-2186

```
 2142      async def suspend(self):
 2143          """Suspend (pause) domain.
 2144  
 2145          :raises qubes.exc.QubesVMNotRunningError: \
 2146              when domain is already shut down.
 2147          """
 2148  
 2149          if not self.is_running() and not self.is_paused():
 2150              raise qubes.exc.QubesVMNotRunningError(self)
 2151  
 2152          if self.features.check_with_template("qrexec", False):
 2153              try:
 2154                  await asyncio.wait_for(
 2155                      self.run_service_for_stdio("qubes.SuspendPre", user="root"),
 2156                      qubes.config.suspend_timeout,
 2157                  )
 2158              except subprocess.CalledProcessError as e:
 2159                  self.log.warning(
 2160                      "qubes.SuspendPre failed with %d (stderr: %s), suspending "
 2161                      "anyway",
 2162                      e.returncode,
 2163                      qubes.utils.sanitize_stderr_for_log(e.stderr),
 2164                  )
 2165              except asyncio.TimeoutError:
 2166                  self.log.warning(
 2167                      "qubes.SuspendPre timed out after %d seconds, suspending "
 2168                      "anyway",
 2169                      qubes.config.suspend_timeout,
 2170                  )
 2171          try:
 2172              async with self.change_libvirt_state(event="PMSUSPENDED"):
 2173                  self.libvirt_domain.pMSuspendForDuration(
 2174                      libvirt.VIR_NODE_SUSPEND_TARGET_MEM,
 2175                      0,
 2176                      0,
 2177                  )
 2178          except libvirt.libvirtError as e:
 2179              if e.get_error_code() == libvirt.VIR_ERR_OPERATION_UNSUPPORTED:
 2180                  # OS inside doesn't support full suspend, just pause it
 2181                  await self.pause()
 2182              else:
 2183                  self.log.warning("Failed to suspend qube")
 2184                  raise
 2185  
 2186          return self
```

### Kicksecure_desktop-config-dist@f56c393e97f9 usr/lib/tmpfiles.d/desktop-config-dist.conf:1-5

```
    1  ## Copyright (C) 2025 - 2025 ENCRYPTED SUPPORT LLC <email>
    2  ## See the file COPYING for copying conditions.
    3  
    4  d /run/backlight-tool-dist 0777 root root -
    5  Z /run/backlight-tool-dist/* 0666 root root -
```

### Kicksecure_desktop-config-dist@f56c393e97f9 usr/bin/backlight-tool-dist-handler:142-151

```
  142  backlight_set_val_from_file() {
  143    local bl_pct
  144  
  145    if ! bl_pct="$(read_integer_file "$bl_pct_file" '1' '100')" ; then
  146      printf '%s\n' "$0: ERROR: Missing or invalid backlight percentage data!" >&2
  147      return 1
  148    fi
  149  
  150    backlight_set_val "$bl_pct" || return 1
  151  }
```

### Kicksecure_desktop-config-dist@f56c393e97f9 usr/bin/backlight-tool-dist-handler:187-192

```
  187  bl_driver="$(get_backlight_driver)" || exit 1
  188  
  189  case "${1:-}" in
  190    'get') backlight_get_val || exit 1;;
  191    'set') backlight_set_val_from_file || exit 1;;
  192    'inc') backlight_mod_val 'inc' || exit 1;;
```

### Kicksecure_desktop-config-dist@f56c393e97f9 usr/lib/python3/dist-packages/livecheck/livecheck.py:1015-1028

```
 1015          decode_re: Pattern[str] = re.compile(r"\\\d+")
 1016          for wfl_idx, writable_fs_list in enumerate(
 1017              (safe_writable_fs_list, unsafe_writable_fs_list)
 1018          ):
 1019              for wf_idx, writable_fs in enumerate(writable_fs_list):
 1020                  octal_escape_list: list[str] = decode_re.findall(writable_fs)
 1021                  for octal_escape in octal_escape_list:
 1022                      octal_str: str = octal_escape.strip("\\")
 1023                      try:
 1024                          octal_int: int = int(octal_str, 8)
 1025                      except ValueError:
 1026                          continue
 1027                      real_char: str = chr(octal_int)
 1028                      writable_fs = writable_fs.replace(octal_escape, real_char)
```

### Kicksecure_desktop-config-dist@f56c393e97f9 usr/lib/python3/dist-packages/livecheck/livecheck.py:1356-1371

```
 1356      for arg in sys.argv[1:]:
 1357          match arg:
 1358              case "--gui":
 1359                  use_gui_mode = True
 1360                  mode_chosen = True
 1361              case "--cli":
 1362                  use_gui_mode = False
 1363                  mode_chosen = True
 1364              case "--show-window":
 1365                  show_window = True
 1366              case _:
 1367                  print(
 1368                      f"ERROR: Unrecognized argument '{sys.argv[1]}'!",
 1369                      file=sys.stderr,
 1370                  )
 1371                  sys.exit(1)
```

### Kicksecure_desktop-config-dist@f56c393e97f9 usr/libexec/desktop-config-dist/start-lxqt-session:91-104

```
   91    for check_config_line in "${pcmanfm_qt_check_config_lines[@]}"; do
   92      if ! grep --quiet --ignore-case --fixed-strings -- "^${check_config_line}\$" <<< "${pcmanfm_qt_settings_conf_contents}" ; then
   93        bail_on_config_reset='true'
   94        break
   95      fi
   96    done
   97    if [ "${bail_on_config_reset}" = 'true' ]; then
   98      break
   99    fi
  100  
  101    for check_config_line in "${lxqt_panel_check_config_lines[@]}"; do
  102      if ! grep --quiet --ignore-case --fixed-strings -- "^${check_config_line}\$" <<< "${lxqt_panel_conf_contents}" ; then
  103        bail_on_config_reset='true'
  104        break
```

### Kicksecure_desktop-config-dist@f56c393e97f9 usr/lib/python3/dist-packages/backlight_tool_dist/backlight_tool_dist.py:18-25

```
   18  from types import FrameType
   19  from PyQt5.QtCore import (
   20      Qt,
   21      QTimer,
   22  )
   23  from PyQt5.QtWidgets import (
   24      QApplication,
   25      QDialog,
```

### Kicksecure_desktop-config-dist@f56c393e97f9 debian/control:15-18

```
   15  Package: desktop-config-dist
   16  Architecture: all
   17  Depends: python3, helper-scripts, python3-pyqt6,
   18   ${misc:Depends}
```

### Kicksecure_desktop-config-dist@f56c393e97f9 usr/lib/systemd/user/livecheck.service:1-8

```
    1  ## Copyright (C) 2025 - 2026 ENCRYPTED SUPPORT LLC <email>
    2  ## See the file COPYING for copying conditions.
    3  
    4  [Unit]
    5  Description=Live status monitor (user service)
    6  ConditionPathExists=!/usr/share/qubes/marker-vm
    7  
    8  [Service]
```

### whonix-firewall history

```
50fc4ac 2017-12-02T19:23:56+00:00 Patrick Schleizer
Setting firewall_mode always to full by default because the following
usability issues are not yet resolved. Help welcome!
Non-Qubes-Whonix: enable sdwdate-gui systray by default
https://phabricator.whonix.org/T636
Qubes-Whonix: make sdwdate-gui Qubes friendlhttps://phabricator.whonix.org/T534

firewall_mode=full

commit 67396ed465e597bd7167dfcc98097a2fa92fc6c8
Author: Claude <email>
Date:   Thu Apr 9 20:18:32 2026 +0000

    Fix --mode CLI option being overridden by config files

    get_options() runs before source_config_folder(), so the config file's
    firewall_mode=full was overwriting the --mode CLI value. Fix by storing
    the CLI value in a separate firewall_mode_cli variable (initialized in
    common_variables_defaults_pre, set in get_options), then applying it at
    the start of firewall_mode_detection() where it takes precedence over
    the config file setting.

    https://claude.ai/code/session_012mEmFr2YCscBvPKLoxz4eu

commit 39edca46450c46ef133c52e5a5ce84b5773a983a
```

### sdwdate history of the env-var line

```
5262c9d 2016-09-15T13:24:01+00:00 Patrick Schleizer enter Whonix firewall timesync-fail-closed mode before suspend / enter Whonix firewall full mode after resume and clock-fix
```
### dom0 /usr/bin/qvm-sync-clock (qubes-core-dom0-4.3.53-1.fc41, read on perf3bm)

```
53:        regexp = rb'\A\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2},[0-9]{9}\+00:00\n\Z'
56:        regexp = rb'\A\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\+00:00\n\Z'
69:    if untrusted_date_out[:19] <= b'2022-07-10T17:08:31':
74:        subprocess.check_call([b'date', b'-u', b'-I' + precision, b'-s',
77:        subprocess.check_call([b'/sbin/hwclock', b'--systohc'],
```
### Tor <version> -> 0.4.9.18: mechanism functions unchanged

```
update_current_time diff_lines=0
circuit_note_clock_jumped diff_lines=0
circuit_predict_and_launch_new diff_lines=0
circuit_build_needed_circs diff_lines=0
channelpadding_get_circuits_available_timeout diff_lines=0
src/feature/stats/predict_ports.c whole-file diff_lines=0
src/feature/control/control_getinfo.c whole-file diff_lines=0
src/app/main/main.c whole-file diff_lines=0
src/core/mainloop/netstatus.c whole-file diff_lines=0
116:#define CBT_DEFAULT_MIN_CIRCUITS_TO_OBSERVE 100
127:#define CBT_DEFAULT_TEST_FREQUENCY 10
```

### Tor excerpts

See `tor-<version>.md` in this folder (functions extracted by name at tag tor-<version>, the version shipped in whonix-gateway-18).
