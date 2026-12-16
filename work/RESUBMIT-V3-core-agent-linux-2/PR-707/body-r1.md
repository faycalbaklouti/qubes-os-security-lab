In Debian qubes, the printer tray applet of system-config-printer starts at login even when the cups service is disabled, which is the default, and no local CUPS runs. qubes-core-agent recommends system-config-printer, so Debian templates usually have it. control-printer-icon.sh is meant to hide the applet in that case. But systemd runs it only after cups.service starts, so with the service disabled it never runs.

Add an autostart drop-in that starts the applet only if /run/qubes-service/cups exists. org.gnome.Evolution-alarm-notify.desktop already does the same with the evolution-data-server flag. With the cups service enabled, the applet starts as before. A user's own copy of the autostart entry still takes priority. A separate commit adds a unit test for the entry.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with the debian-13-xfce template, which has system-config-printer 1.5.18-4. I built qubes-core-agent 4.3.48 packages from release4.3 with and without the drop-in, and the drop-in file is identical to the one in this PR. With cups off, applet.py was running 25 s after the session started without the drop-in, and it did not start with it. With the cups service enabled, it started as before. `./run-tests` and CI's shellcheck line pass on each commit, and the new test fails on main without the drop-in. I didn't test Fedora templates, because they don't install system-config-printer by default. Full logs: PROOF_URL

</details>

<details><summary>Without the drop-in, cups off</summary>

```
   [base-cupsoff] drop-in: cat: /etc/qubes/autostart/print-applet.desktop.d/30_qubes.conf: No such file or directory
   [base-cupsoff] applet processes: 912 /usr/bin/python3 /usr/share/system-config-printer/applet.py
```

</details>

<details><summary>With the drop-in, cups off</summary>

```
   [pr-cupsoff] drop-in: [Desktop Entry] AutostartCondition=if-exists /run/qubes-service/cups
   [pr-cupsoff] applet processes:
```

</details>

<details><summary>With the drop-in, cups on</summary>

```
   [pr-cupson] cups service: on; /run/qubes-service/cups: /run/qubes-service/cups
   [pr-cupson] applet processes: 907 /usr/bin/python3 /usr/share/system-config-printer/applet.py
```

</details>

<details><summary>Unit test: the test commit alone on main, then the series</summary>

```
test_00_print_applet_needs_cups_service (qubesagent.test_autostart_dropins.TestAutostartDropins.test_00_print_applet_needs_cups_service) ... FAIL
Ran 36 tests in 0.351s
OK
```

</details>

Written with AI assistance: AI models found the problem, wrote the change, the test and this description, and ran the live test on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.
