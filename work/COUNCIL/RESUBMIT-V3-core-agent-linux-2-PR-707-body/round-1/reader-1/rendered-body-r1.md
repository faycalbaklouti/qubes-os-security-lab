In Debian qubes, the system-config-printer tray applet starts at login even with cups disabled (the default) and no local CUPS running. qubes-core-agent recommends system-config-printer, so Debian templates usually have it. systemd runs control-printer-icon.sh only after cups.service starts, so the script never gets to hide the applet when cups is disabled.

Start the applet only if /run/qubes-service/cups exists, using an autostart drop-in. org.gnome.Evolution-alarm-notify.desktop already does the same with the evolution-data-server flag.  User autostart entries still take priority. 

[collapsed: Testing and verification]

[collapsed: Without the drop-in, cups off]

[collapsed: With the drop-in, cups off]

[collapsed: With the drop-in, cups on]

[collapsed: Unit test: the test commit alone on main, then the series]

Written with AI assistance: AI models found the problem, wrote the change, the test and this description, and ran the live test on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.
