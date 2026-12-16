In Debian qubes, the system-config-printer tray applet starts at login even with cups disabled (the default) and no local CUPS running. qubes-core-agent recommends system-config-printer, so Debian templates usually have it. systemd runs control-printer-icon.sh only after cups.service starts, so the script never gets to hide the applet when cups is disabled.

Start the applet only if /run/qubes-service/cups exists, using an autostart drop-in. org.gnome.Evolution-alarm-notify.desktop already does the same with the evolution-data-server flag. User autostart entries still take priority.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with debian-13-xfce (system-config-printer 1.5.18-4). I built qubes-core-agent 4.3.48 packages from release4.3 with and without a drop-in identical to this PR's. With cups off, applet.py was running 25 s after login without the drop-in but did not start with it. With cups on, it started as before. `./run-tests` and CI's shellcheck line pass on each commit, and the new test fails on main without the drop-in. I didn't test Fedora templates, because they don't install system-config-printer by default. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-agent-linux__707-v3/README.md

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
Ran 36 tests in 0.457s
OK
```

</details>

Written with AI assistance: AI models found the problem, wrote the change, the test and this description, and ran the live test on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.
