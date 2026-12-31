# Defensive fixes for the app menu, appmenus, Whonix firewall and YubiKey login

These patches fix defects that break the Qubes OS app menu, application menus, the Whonix firewall and the dom0 YubiKey login.
Two of them touch security-relevant behavior, but no exploit was run and no security impact is claimed.
An IPv4 CIDR in the firewall allow list can open more outgoing traffic than configured.
The key files of the YubiKey package are readable by every dom0 user.

## Contents

The patches are in `patches/` with one directory per repository, numbered for `git am`.
The file `trees.json` records the base commit and the resulting tree of each series.
Tests are always in their own commit, after the fixes.
The script `verify.sh` reruns every check against clean clones, and `verification.log` is its output.
The directory `harnesses/` holds the scripts that exercise the shell code, which has no test suite of its own.

## What the patches change

The app menu (qubes-desktop-linux-menu) gets four fixes and one tests commit.
Unchecking "Show recent applications" did nothing while "Sort running qubes" was on.
The settings app kept running after its window closed.
Right-clicking "Start qube" favorited "Qube Settings".
A netvm reset did not refresh the network indicator.

Application menus (qubes-desktop-linux-common) get four fixes and one tests commit.
The command `qvm-appmenus --get-available` ignored its template option without a field list.
An empty whitelist installed every template icon.
An empty qubes group raised IndexError in the event handler.
The tail of a line over 1024 bytes was parsed as a line of its own, so a qube could define entries it never listed.

The Whonix firewall (whonix-firewall) gets two fixes and one tests commit.
A /24 entry in the allow list also allowed all TCP traffic to the IPv6 block ::/24.
IPv6 entries made the generated ruleset invalid, so the firewall failed to load.
The loader locked the firewall down in a Qubes TemplateVM, which the starter script supports.
The tests commit adds a dry-run case with its `nft --check` output.

The YubiKey login (qubes-app-yubikey) gets four fixes and no tests commit, because the repository has no test suite.
The key and password files were readable by every dom0 user and are now limited to root and the qubes group.
A NitroKey3 unlock succeeded when sudo could not save the counter, so the saved counter fell behind the key and later unlocks failed.
A secret stored without Base32 padding was rejected.
A blank line with spaces in the hashed password file locked every login out.

## Results

Each repository ran on its base commit with the new tests, and again with the patches.
The new tests fail on the base and pass with the patches, as the log shows.
The firewall suite passes 105 cases with `nft --check`.
The loader run in a TemplateVM exits 1 on the base and 0 with the patch.
The package built from the patched spec installs the directory as 0750 and the files as 0640, owned by root and the qubes group.
The YubiKey script is clean under shellcheck.
The menu and common code pass black and pylint as they did before.

## Not covered

Nothing ran on a live Qubes OS system, so the menu was not checked on a real display and the YubiKey code ran against stub keys.
The menu test for the main window needs GtkLayerShell and could not run here, so the main window code was not exercised.
The legacy whitelist lookup on qube creation is left alone, because an existing test pins the current behavior.
The starter script still sends a Whonix-Gateway TemplateVM to the workstation firewall.
The lockdown still keeps the IPv6 nat table, and the settings launcher still exits 0 on its error.

Written with AI assistance: Claude Sonnet 5.5 wrote the patches and the text, and Gemini 4 Neon reviewed them, without hand checks.
