
import re, sys
P = "/srv/qubes-lab/runs/completion-20261212/R1/proof/QubesOS__qubes-core-admin-linux__254-keyring"
OUT = "/srv/qubes-lab/runs/completion-20261212/R1/254/pr-body.md"
PROOF_URL = sys.argv[1]
ansi = re.compile(r"\x1b\[[0-9;]*m")
def log(name):
    return ansi.sub("", open(f"{P}/logs/{name}").read()).strip("\n")
def fold(summary, text):
    return f"<details><summary>{summary}</summary>\n\n```\n{text}\n```\n\n</details>\n"
prose = f"""qubes-receive-updates accepts packages whenever the UpdateVM sends them, and checks their signatures against every key in dom0's RPM database. On a fresh R4.3 install that database also has the devel and community templates keys (QubesOS/qubes-issues#11404), so a compromised UpdateVM can put a devel build into a normal dom0 update. Parallel transfers also each get their own 90% of the free space, and race on `/var/lib/qubes/updates/rpm`.

With this change, qubes-dom0-update writes the signing keys of the repositories enabled for the run, after `--enablerepo` and `--disablerepo`, to `/var/lib/qubes/updates/keyring.asc` before it starts the download, and removes the file once the packages are received. qubes-receive-updates refuses a transfer while that file is missing, checks the packages against its keys only (imported into a temporary RPM database for the existing `rpmkeys -K` check), and holds a lock on it, so one transfer runs at a time.

The key list comes from `dnf --dump-repo-config` on `/etc/yum.repos.d`, the repository files dom0 also sends to the UpdateVM, so dnf resolves `$releasever` and the repository options. A `gpgkey` that isn't a local `file://` path is skipped with a warning, so packages signed only by such a key are refused. If no key is left, for example with `--disablerepo='*'`, qubes-dom0-update stops before the download. A run killed with SIGKILL leaves the file behind until the next run, which removes it first.

Tested in a nested Qubes OS 4.3.2 lab (KSM on at L0) with `qubes-core-dom0-linux` RPMs built from this branch and from main (f2120f6), installed with `rpm -U`. For the cases below, the UpdateVM (`sys-firewall`) ran a stand-in for its download script that sends what the test names, as a compromised UpdateVM could. Stock 4.3.26 behaves like main in all four.

| The UpdateVM sends | main | This PR |
|---|---|---|
| A Qubes-signed package while no update runs | accepted into the dom0 cache | refused: `No dom0 update in progress` |
| During an update, a package signed by the devel key | accepted, dnf downloads it as an upgrade | refused: `digests SIGNATURES NOT OK` |
| During an update, a package signed by the R4.3 unstable key | accepted | refused; accepted with `--enablerepo=qubes-dom0-unstable` |
| During an update, 4 transfers at once | 4 `qfile-dom0-unpacker`, `FileNotFoundError` tracebacks | 1; the other 3 get `Another update transfer is in progress` |

With the real download script and this PR, a download, the install from the cache, `--check-only`, `qubes-vm-update --targets dom0`, and the updater GUI's two dom0 calls with a tzdata update available all worked, and the file was gone after each run. A container run of the key selection covers the disabled-repository, https, missing-key and no-key cases.

Not run: real hardware, and the progress-reporting path for UpdateVMs with 4.4 agent packages (the lab's templates have 4.3 agents). On release4.3 the qubes-dom0-update part needs a small manual merge, because that branch has no progress-reporting path.

Record and logs: {PROOF_URL}
"""
folds = [
    fold("main (f2120f6): the four cases", log("e2e-control.log")),
    fold("This PR: the four cases, a failing download, and normal use", log("e2e-revision.log")),
    fold("This PR: qubes-vm-update and the updater GUI's dom0 calls",
         log("e2e-revision-gui-path.log") + "\n\n" + log("e2e-revision-gui-update.log")),
    fold("Key selection in a Fedora 41 container", log("key-selection-container.log")),
]
body = prose + "\n" + "\n".join(folds) + "\nRelated to QubesOS/qubes-issues#11404\n\nWritten with AI assistance.\n"
open(OUT, "w").write(body)
print("bytes", len(body.encode()), "chars", len(body), "visible-prose lines", prose.count("\n"))
assert len(body) < 65536
assert "\x1b" not in body
for bad in ("aws", "lab r1", "172.31", "R1:", " — "):
    print(repr(bad), "present" if bad in body else "absent")
