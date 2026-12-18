# FINDINGS-INPUT-DIV-20261218 lane notes

skills loaded: clear-human-communication qubes-description-quality qubes-code-quality qubes-submission-council 2026-12-18T13:14Z
model: anthropic/claude-opus-5-5 (writer gate; Fable unavailable at start, see family.note)
tracker base: 8807b9c50138f077c47aae21612223a380ac87ab

GUID (finder only, IDs/tags/tiers): GUID-01 sec:mid live bare metal + source; GUID-02 bug:low live bare metal + source; GUID-03 bug:low live bare metal + source
XORG-X11 (finder only): XORG-X11-01 sec:mid live bare metal; XORG-X11-02 bug:low source only

## Claim check against raw logs (18 Dec, Opus 5.5)
- WM verifier results.json/drive.log: stock 2/2; FSP fresh 5/5; FSP clicked 0/5; two windows V2 5/5, V1 0/5, dom0 term 0/3; after close V1 5/5; keys 1/1 (guest KEY 113 = keyval q); precondition 31/31; xfwm4 settings restored, qubes_left 0, rpm -V rc=0. boot e9a577f1 (host B), KSM 0.
- WM finder JSON (host A, boot 7824a2b8, KSM 0): fsp1 5/5, fsp2 0/5, fsp3 close 5/5, fsp3b v1 0/5 v2 5/5, fsp4 layer 0/3, fsp5 focus_new=false map 0/3 raised 3/3; stock dom0 term 5/5, vault 5/5, Qube Manager 3/3, qrexec agent 3/3, Global Config 3/3 (part2, part3), unmap+remap 3/3, oversized OR demotion 1/1, screensaver lock held. App Menu: appmenu.json 3/3 focus moved + menu hid (real qubes_menu code run as 2nd instance by wrapper); part3/part4 menu attempts not used (part4 trial 2 matched xfce4-notifyd). OR over App Menu idx 66>2 (appmenu.json); over qui-devices menu 64>63 (part4), 69>67 (part3).
- WM-04 tray: run 1 icon not docked (root -9052,-9999) 0 trapped; part2 icon not found (no trials); part3 docked at 923,4: trapped 4/5, key delivered 3. Finder-only.
- Mechanism lines: qubes-gui-daemon cd07ead xside.c 385-389, 775-794, 1924-1932 (callers 1942, 1984), 2000-2005; 0931476 (2021-06-05, Demi Marie Obenour, 'Avoid rogue screen locking', Fixes #3727). xfwm4 4.18.0 display.c 553, netwm.c 1597/1619, client.c 2086 (clientUnframe), focus.c 141/193/198; xfconf 4.18.3 perchannel-xml.c 1028. GitHub mirror tag files byte-identical to the release tarball. Qubes xfwm4 patches don't touch these functions.
- DOM0-TOOLS finder run.log (host B, same boot e9a577f1): prompt focus 0.26-0.42 s; D1..D8, N1..N4 as summarised; R1 mistimed (first Enter approved B; only 1 prompt left) -> verifier V-P1 correct: Enter +0.313 ignored (2 open), +1.360 approved B rc=0, +0.091 on A ignored, Escape refused A rc=126; V-P2 Down+Return +0.455 blocked.
- INPDIV-01: finder G-shipped-amp shows 'qubes.MyOperation', G-settext-amp shows the name (screenshots viewed). Verifier V-G1 single qube ask, focus +0.350 s, vault preselected, Return +0.30 ignored; V-G2 markup in manufacturer field renders (red 741 px, link 350 px, height 273 vs 241), click opened 'tmp - Thunar' pid 2506; V-G3 patched copy shows literal text. 2 Gtk-WARNING lines (shipped). Restore rpm -V printed '.M....... /var/run/qubes' (mode of runtime dir), not 'clean' as SUMMARY says.
- Sources: device agent line 162 unchanged on main e6af4d5; usb-proxy v4.3.6 core3ext.py:302 name<-serial bug, fixed b59e15d (2026-12-07, in v4.3.8); core-admin utils.py:241 default_target for one target; udev-usb-add-change:19 DESC from ID_VENDOR_ENC/ID_MODEL_ENC; Global Config device_attachments.py 747-753 + 869 set_markup (source only); qui/decorators.py device_hbox has no caller.
- Input proxy: finder H: EV=7 KEY=90000.. REL=3, 13 sent, 3 delivered, terminal ''. Verifier V-H2b: mouse mask 0x100 held -> 0x0 after EOF; tablet ABS=3, pen/touch released at EOF; gen_input.py sent KEY_A/ENTER/LEFTCTRL/LEFTMETA/F1, MSC_SCAN, SW_HEADPHONE_INSERT, LED_CAPSL, none delivered. V-H (run.log) X pointer probe segfaulted; V-H tablet ABS=0 due to wrong struct size, redone in V-H2b.
- GitHub (anonymous API, 8 calls): #10206 open (Atrate 16 Dec comment links xside.c L2000-2005); #6768 open; #9767 open; #8672 open; #9822 closed by author; xfwm4 PR #20: HW42 2025-02-19 'convenience feature not a security feature'; marmarek 2025-02-20 new windows get focus by default, UX problem; closed 2025-09-20. #366 open (snapshot 13:09Z), marmarek 16 Dec 'Escaping when displaying them is IMO the correct approach'. #11384 open, P: minor, pr submitted.

## Decisions and deviations (for SUMMARY.md)
- No advisory page: no finding is both rated sec by the priority judge and confirmed by its checker (WM-01/02 bug:low by the priority judge, INPDIV-01 bug:low by its checker, GUID/XORG unverified).
- Proof folders: one per verified track, named after its confirmed finding, holding every raw file of both runs; the runs wrote combined files (several claims per JSON/log), so per-claim folders would split or duplicate verbatim files. Claims get README sections with anchors.
- work/ links: the brief asked for links to work/EXP-INPUT-DIV-GUID-20261218/ and work/EXP-INPUT-DIV-XORG-X11-20261218/; style-check FAILs on lane IDs anywhere in the text (link targets included), and the standing rule is that nothing goes out with a FAIL. The page links work/README.md (the mirror) and names the folders by INPUT-DIV-GUID / INPUT-DIV-XORG-X11.
- Model and provider names moved into the Models used line (style-check model-name rule); the not-verified reasons are stated without names in the table.
- Lab qube names (e2e-*) kept in raw logs and scripts (tracker precedent), not in README text (style-check).
- Council on docs-prose.patch (the diff of the three pages) with a fact sheet, as FINDINGS-HW-AMD1BM, -EXP-U58, -XEN-CPU-SIDECHAN, -ENTRY-POINTS did; raw logs and scripts are verbatim records, not prose for a cut-only pass.
- Not used because not in the logs: WM verifier's '/general/theme = Slick' observation (logs hold only the file content); DOM0-TOOLS verifier's 'rpm -V clean' (its log shows one mode line on /var/run/qubes, stated as such); first run removal of qubes (not logged; only settings restore is logged).
- Attributed but not logged: the DOM0-TOOLS checker's review of dom0 link handlers (said so on the page).
## style-check WARN answers
- notes page S6 long_sentence on the Models used line: the line must be one line listing every step (checker's models-line rule); split would break that rule.
