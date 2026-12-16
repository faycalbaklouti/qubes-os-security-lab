# Context for the shape review of QubesOS/qubes-desktop-linux-xfce4#39

- Tree that would ship: `838f32e190b479976d8fcb96384f661a4b6e21e7` (commit `a5444463d4b4f18dddf129a7c09d4e3eb807e40d`). It's one commit on upstream `main` `ca3b66e8c793c9b0e51f04227128d3a7a83f38fd`, written in this lane.
- The full repository at exactly that commit is checked out read-only at `/srv/lanes/RESUBMIT-V3-desktop-linux-xfce4/work/repo`. `git -C /srv/lanes/RESUBMIT-V3-desktop-linux-xfce4/work/repo diff origin/main` shows the change. Read `update-xfce-config` in full (the helpers `reset_xfconf_if_default` and `reset_xfcommand_if_default` and steps 1-3), plus `xfce4-keyboard-shortcuts.xml`, `Makefile`, `xfce4-settings-qubes.spec.in` and `debian/`. Don't edit anything.
- The repository has no unit tests and no lint job. CI builds and installs the package: GitLab pipeline 3192441411 on this tree passed all 23 jobs.
- The problem: QubesOS/qubes-issues#10688, reported by a user. Ctrl+Alt+L opens the logout dialog instead of locking on R4.3, because `<Primary><Alt>l` (xflock4) and `<Control><Alt>L` (xfce4-session-logout) parse to the same key. libxfce4ui copies `/commands/default` into the user's `/commands/custom` at first login, so existing profiles hold a copy.
- End-to-end proof on this tree (a build of commit 2649e04, same tree): stock, main, fix on an existing and on a new profile, regressions, stock restored. https://github.com/faycalbaklouti/qubes-os-security-lab/blob/41542becd2a6c676109046367a4bb578c69f426d/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/README.md
- Mechanical checks (this lane):
  - `style-check --kind shape`: 0 FAIL, 1 WARN `same-stmt` (the fourth call of `reset_xfcommand_if_default`).
  - `style-check --kind commit-msg`: 0 FAIL, 0 WARN.
  - `sh -n`: clean.
  - `shellcheck -e SC1117`: 6 findings on base and on head, none new.
- Shortstat against main: 2 files changed, 5 insertions(+), 2 deletions(-).
- The author's owner note, duplication counts and decision are in DECISION.md (artifact).
