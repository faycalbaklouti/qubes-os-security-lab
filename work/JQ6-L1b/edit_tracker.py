#!/usr/bin/env python3
"""JQ6-L1b: apply L1b's remaining tracker corrections (advisories 53 and 23, README chain 5)."""
import re
import shutil
from pathlib import Path

TRK = Path("/srv/qubes-lab/tracker")
KIT9 = Path("/srv/qubes-lab/runs/completion-20261212/L1b-firewall-gui-builder/kits/i-9")
ADV = TRK / "advisories/02-outside-threat-model-worth-fixing"
A53 = next(ADV.glob("53-*.md"))
A23 = next(ADV.glob("23-*.md"))
PROOF9 = TRK / "proofs/QubesOS__qubes-builderv2__host-git-config"
MAPNOTIFY = ("https://github.com/faycalbaklouti/qubes-os-security-lab/blob/"
             "be2b217d16c8034e13092e296e7d5425d28f157d/proofs/"
             "QubesOS__qubes-gui-daemon__mapnotify-map-info/README.md")

# 1. builderv2 host-git proof folder (harness tier)
PROOF9.mkdir(parents=True, exist_ok=True)
shutil.copy(KIT9 / "tests/host_git.py", PROOF9 / "host_git.py")
ansi = re.compile(r"\x1b\[[0-9;]*m")
for log in sorted((KIT9 / "logs").glob("*.log")):
    text = ansi.sub("", log.read_text())
    text = re.sub(r"/srv/qubes-lab/runs/completion-20261212/L1b-firewall-gui-builder/work-i9", "/tmp/w", text)
    text = text.replace("-e Uncommitted", "Uncommitted")
    (PROOF9 / log.name).write_text(text)
(PROOF9 / "README.md").write_text("""# qubes-builderv2: which host-side git commands run helpers from a fetched `.git/config`

Not sent upstream. Recorded to correct advisory 53 and the README's chain 5.

`host_git.py` builds a normal git checkout the way the fetch executor's copy-out leaves it, adds one helper to its
`.git/config` (plus a `.gitattributes` line where the helper needs one), changes one file, and then calls the real
`qubes-builderv2` code (`main` `12fc331b832e`) that runs git on the host against that directory. Each helper only
creates a marker file.

| Code path | `core.fsmonitor` | `filter.x.clean` | `diff.external` | `diff.x.textconv` |
|---|---|---|---|---|
| `QubesComponent.get_version()` | no | no | no | no |
| `QubesComponent.get_source_commit_hash()` | no | no | no | no |
| `qb package diff` (manual developer command) | runs | runs | runs | runs |

Same result with git 2.43.0 (`host-git-ubuntu-git2.43.log`) and git 2.54.0 in a Fedora 42 container with
builderv2's Python dependencies (`host-git-fedora42.log`). Evidence tier: harness with real git and real builderv2
code, not a build on a real Qubes builder.

Why it was not sent: only a compromised fetch executor can write `.git/config` (a clone does not transfer config),
and that executor already decides which source the host builds, because tag verification runs inside it. The host
path that remains needs a developer to run `qb package diff` by hand. git has no switch to ignore a repository's
own config (`filter.*.clean` still runs under `-c core.fsmonitor=false --no-ext-diff --no-textconv`), so there is
no small fix; the real fix would run `qb package diff` in an executor, which is a feature change.

Reproduce: `python3 host_git.py <qubes-builderv2 checkout> <empty workdir>` (exit 1 if any helper ran).
""")

# 2. Advisory 53 note
t = A53.read_text()
note53 = (
    "\n> **Corrected 12 Dec (`qubes-builderv2` host `git`):** this page and README chain 5 said that the host-side "
    "`QubesComponent.get_version()` and `get_source_commit_hash()` run helpers named in a `.git/config` copied out of "
    "the fetch cage. A retest with real git 2.43 and 2.54 against the real builderv2 code found that they don't: "
    "none of `core.fsmonitor`, `filter.<x>.clean`, `diff.external` or `diff.<x>.textconv` ran. Only the manual "
    "`qb package diff` developer command runs them "
    "([harness proof](../../proofs/QubesOS__qubes-builderv2__host-git-config/README.md)). The attacker must already "
    "control the fetch cage, which decides the built source anyway. **Not sent upstream** (recorded as do-not-send): "
    "it needs an already compromised fetch cage, and there is no small fix. The builderv2 host-`git` part of the "
    "patch below stays in this repository only.\n"
)
anchor = "\n| | |\n|---|---|\n| **Classification**"
assert "Corrected 12 Dec (`qubes-builderv2` host `git`)" not in t
assert t.count(anchor) == 1
t = t.replace(anchor, note53 + anchor, 1)
old_row = ("(2) Host-side `git` calls (`QubesComponent.get_version()`, `get_source_commit_hash()`, `qb package diff`, "
           "and post-`copy_out` `FetchPlugin.run()`) ran directly on `.git/` returned by the untrusted `fetch` cage;")
assert t.count(old_row) == 1
t = t.replace(old_row, old_row[:-1] + " *(Corrected 12 Dec: of these, only the manual `qb package diff` was shown to "
              "run `.git/config` helpers; `get_version()` and `get_source_commit_hash()` did not; not sent upstream)*;", 1)
A53.write_text(t)

# 3. README chain 5
readme = TRK / "README.md"
r = readme.read_text()
old = "host `git` calls on `.git/` from the fetch cage ran `.git/config` `core.fsmonitor` helpers ("
assert r.count(old) == 1
r = r.replace(old, "host `git` on `.git/` from the fetch cage ran `.git/config` helpers. **Corrected 12 Dec:** only "
              "the manual `qb package diff` command runs them, not `get_version()` or `get_source_commit_hash()` "
              "([retest](proofs/QubesOS__qubes-builderv2__host-git-config/README.md)); it needs an already "
              "compromised fetch cage, so it was not sent upstream (", 1)
readme.write_text(r)

# 4. Advisory 23 note
t = A23.read_text()
anchor23 = "\n## Plain-English summary"
assert t.count(anchor23) == 1 and "Corrected 12 Dec (per finding)" not in t
note23 = f"""
> **Corrected 12 Dec (per finding).** The three findings on this page now have separate verdicts. Some lane notes
> called the MapNotify leak `H03-02`; on this page it is `H03-03`, and `H03-02` is the `_NET_FRAME_EXTENTS` item.
>
> - **MapNotify leak (`H03-03`):** shown live on bare-metal Qubes OS 4.3.2 ([proof]({MAPNOTIFY})). A `qubes-guid`
>   built from upstream `main` (`4d8c2519`) sent `transient_for` = `0xbcb79b5a` in 5 of 5 tray-icon `MSG_MAP`
>   messages; the one-line `= {{ 0 }}` fix sent 0. The installed 4.3.20 package sent 0 in 10 of 10 runs, although its
>   machine code has the same unwritten stack slot. The test binaries were built in a Fedora 41 container and run by
>   hand next to the stock daemon; no rebuilt RPM was installed in dom0. Still unfixed on upstream `main`. The PR is
>   ready but **not opened yet** (low impact, and nine of our `qubes-gui-daemon` PRs are still waiting for review).
> - **Stale `_NET_FRAME_EXTENTS` (`H03-02`):** still present on `main`. **Not sent:** low impact (3 of 4 border sides
>   stay visible), and upstream reworked this code on 5 December.
> - **AudioVM microphone state (`H03-04`):** still present on `main` (`mic.py`). It needs its own review before
>   anything is filed; the fix is a design change (trusted attach state in dom0).
"""
t = t.replace(anchor23, note23 + anchor23, 1)
A23.write_text(t)
print("edited", A53.name, A23.name, "README.md", PROOF9.name)
