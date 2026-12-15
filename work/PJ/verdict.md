# PJ priority verdicts (12 Dec)
- qubes-issues#11351 + qubes-gui-daemon#193: [sec:high] kept. Maintainer andrewdavidwong set `P: major` + `security` on 9 Dec (before our suffix rename on 12 Dec). Effect demonstrated live with compromised-qube root replacing its own GUI agent (inside the GUI threat model); stock guid started by qvm-start-daemon in run 5 and Trace 52. Tracker MEDIUM is own severity vs QSB-073/072/128; note added. Titles unchanged.
- Advisory 58 / qubes-issues#11366 + split-gpg2#43: [sec:mid]. Maintainer set `P: default` on 11 Dec. Opt-in package, RSA [S] subkey, needs pkdecrypt_autoaccept or user approval of a misleading decrypt prompt. Tracker HIGH -> MEDIUM (file name kept for permalinks). Titles unchanged.
- Tracker commit 0173174.
