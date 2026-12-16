# Context for the #484 patch round

Branch v3/484 on main 55a87fe7: 4079185 (size limit), aa4d982 (metadata, .source written last), b90011d (tests).
Tree 2b1b404f9b2e935da72056ac2898b21c9fdaf52d. Diff against main: 4 files, +129/-3 (PR head: +286/-24).

CI as .gitlab-ci.yml runs it (Fedora 41 image, core-admin-client main e0746d6f), logs on the lab host:
- main: pylint 10.00/10, 422 passed, 1 skipped, screenshot job passed.
- 4079185: pylint 10.00/10, 422 passed, 1 skipped, screenshots passed. aa4d982: same. b90011d: 426 passed, 1 skipped.
- Arms: on main the new tests error at fixture setup (main has no CLIPBOARD_IMAGE/CLIPBOARD_METADATA); with the fixes'
  function reverted to main's and the constants kept: 3 failed, 1 passed (the 256000-byte copy passes as it should).

Live run 2 on bare-metal Qubes OS 4.3.2 (perf2bm, KSM off), qubes-manager 4.3.25 rebuilt from release4.3 15f8d8e plus the
three commits (clipboard.py byte-identical to this branch): exit 0. Arms: official 4.3.25-1, the test build, official
again, with qubes-gui-daemon 4.4.0 and qubes-gui-agent 4.4.2 built from main for the image clipboard; plus a text copy and
paste with the 4.3 GUI packages, a qube text copy after the dom0 copy, 65000 and 256000 bytes copied, 300000 refused.

qubes-guid's reader: load_clipboard_metadata() in qubes-gui-daemon main 4d8c2519 gui-daemon/xside.c 897-990 (braces on
their own lines, one "key":value per line, missing keys are 0); writer save_clipboard_metadata() 861-895 (16 keys, the
order of DOM0_COPY_METADATA). qui-clipboard's reader json.loads()es it (desktop-linux-manager main 364dc8a9 qui/clipboard.py
223-270) and its dom0 writer write_metadata() writes the same 16 keys (fepitre, 3c27009).
