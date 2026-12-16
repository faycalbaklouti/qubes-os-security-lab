BLOCKING: none

NON-BLOCKING:
- Smallest fix | Remove unused signing keys individually in the existing deferred rotation, preserving the devel host key wherever it is needed. The diff does only that.
- State ownership | `%posttrans` in `qubes-release.spec.in:105` owns rotation. Lines 107–120 select the keys, 121–125 conditionally include the devel host key, 127–129 retain the import list, and 132–133 schedule and execute removal once. No duplicate scheduling or filtering.
- Existing machinery | Searched the checkout for `remove_keys`, `import_keys`, `gpg-pubkey`, `dist_version`, `systemd-run`, RPM erase/import commands, `qubes-repo-devel` and test fixtures. The patch reuses the [existing rotation](https://github.com/QubesOS/qubes-qubes-release/blob/f5da609b469d22952eab4931efb99d4bd8ed01a2/qubes-release.spec.in#L105-L123). No separate helper or unit fixture exists.
- Deletions | None. The stock RPM left installed old keys behind when others were missing (`scriptlet-arms.log:34–52`). Checking `qubes-repo-devel` before the delay lost its key (`scriptlet-arms.log:139–153`); checking when the timer fired preserved it (`live-e2e-20261216.log:112–121`). No tests were added. The scriptlet inspection checks the guard; the RPM database and package acceptance checks exercise behavior.
- Other effects | Individual removal also makes the existing cleanup of obsolete keys effective on partial installations. The `!=`, `||` and `&&` operators implement release selection, optional repository detection and installed-key checks. The five-minute delay, import list, packaged file lists, repository defaults and existing tests remain unchanged.

CHOICE: n/a

VERDICT: ship
