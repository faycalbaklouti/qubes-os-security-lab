BLOCKING: none

NON-BLOCKING:
- Gate the printer applet at login on the existing CUPS service flag. The production diff does only that. | Keep `autostart-dropins/print-applet.desktop:1-2`.
- `vm-systemd/qubes-sysinit.sh:66-82` owns the service flags. `entry_should_be_started()` in `app-menu/qubes-session-autostart:44-67` owns the launch decision. The new drop-in at line 2 is the only added production condition. | No duplicate filter or scheduling logic to remove.
- Searched the autostart entries, session launcher, XDG helpers and test fixtures. The [Evolution drop-in](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/autostart-dropins/org.gnome.Evolution-alarm-notify.desktop#L1-L2) uses the same mechanism. `TestXdg` covers merging, but not the session decision. | Keep the existing helpers and `QUBES_XDG_CONFIG_DROPINS` reuse at `qubesagent/test_autostart_dropins.py:30-31`.
- The test at `qubesagent/test_autostart_dropins.py:15-39` exercises both launch outcomes using the installed drop-in. Line 39 catches a wrong service path that the boolean mock alone would miss. | Delete no test or assertion. The test requires a source checkout, as does `qubesagent/test_tools.py:8-9`.
- `rpm_spec/core-agent.spec.in:1108` packages the new test. The condition applies to system entries across distributions. User overrides, service defaults, existing operators and existing tests remain unchanged. | Keep the RPM entry. No other packaging change is needed.

CHOICE: n/a

VERDICT: ship
