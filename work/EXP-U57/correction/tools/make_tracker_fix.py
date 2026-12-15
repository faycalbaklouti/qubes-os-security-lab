import pathlib
import subprocess

base = pathlib.Path("/srv/lanes/EXP-U57/out/tracker-fix/base")
out = pathlib.Path("/srv/lanes/EXP-U57/out/tracker-fix/files")
recheck = "../QubesOS__qubes-issues__11369-recheck/README.md"

readme = (base / "11369-README.md").read_text()
edits = [
    (
        "# Xen Microarchitectural Mitigations Measurements for QubesOS/qubes-issues#11369\n",
        "# Xen Microarchitectural Mitigations Measurements for QubesOS/qubes-issues#11369\n\n"
        "A re-check on 15 Dec 2026 found that the HWP performance preset doesn't close the frequency channel for a "
        "receiver that sleeps between short reads. In the same re-check, lock hardening made the one-thread "
        "`sched_yield` loop 31 ns (1.2%) slower than on a fresh stock boot, as reported below. A stock boot that had "
        "been up 21 hours was as slow, so a difference this size can't be told apart from differences between boots. "
        f"The re-check has [its own record]({recheck}).\n",
    ),
    (
        "`cpufreq=hwp:hdc=no` alone does not close the Rocket Lake cross-core channel; `EPP=0` or fixed `desired` "
        "closes it at higher idle/active power. |",
        "`cpufreq=hwp:hdc=no` alone does not close the Rocket Lake cross-core channel. `EPP=0` or a fixed `desired` "
        "brought this receiver, which keeps its core busy through a 150 ms window per slot, to chance. A receiver that sleeps between "
        f"short reads still decodes the channel under `EPP=0` ([re-check]({recheck})). |",
    ),
    (
        "Setting `EPP=0` (`performance`) or a fixed `desired` target closed it.",
        "With `EPP=0` (`performance`) or a fixed desired level, this receiver was at chance. In the re-check "
        "on host B, a receiver that sleeps between short reads still decoded 59 to 64 of 64 bits under `performance`, "
        f"and only `desired:35` brought both receivers near chance ([re-check]({recheck})).",
    ),
    ("(`e2e-11369-a` and `e2e-11369-b`, `fedora-44-xfce`, 1 vCPU, 600 MiB, `netvm=none`)",
     "(`fedora-44-xfce`, 1 vCPU, 600 MiB, `netvm=none`)"),
    ("Bare-metal host B three-arm results (KSM OFF, `e2e-11369-a` and `e2e-11369-b` sharing pCPU 2):",
     "Bare-metal host B results in three boots (KSM OFF, both qubes sharing pCPU 2):"),
]
readme = readme.rstrip("\n") + "\n\nModels used: measurements and text by Gemini 4 Neon (14 Dec), corrections of 15 Dec by Claude Opus 5.5.\n"
for old, new in edits:
    if readme.count(old) != 1:
        raise SystemExit(f"README: expected one match for {old[:60]!r}, found {readme.count(old)}")
    readme = readme.replace(old, new)

index = (base / "proofs-README.md").read_text()
old_row = "HWP EPP=128 100% (hdc=no alone doesn't close, EPP=0 closes)"
new_row = ("HWP EPP=128 100% (hdc=no alone doesn't close; EPP=0 brings a 150 ms-average receiver to chance, "
           "not one that sleeps between short reads: see the 11369 re-check)")
if index.count(old_row) != 1:
    raise SystemExit(f"index: expected one match, found {index.count(old_row)}")
index = index.replace(old_row, new_row)

d1 = out / "proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md"
d2 = out / "proofs/README.md"
d1.parent.mkdir(parents=True, exist_ok=True)
d1.write_text(readme)
d2.write_text(index)

a = pathlib.Path("/srv/lanes/EXP-U57/out/tracker-fix/a/proofs/QubesOS__qubes-issues__11369-xen-mitigations")
a.mkdir(parents=True, exist_ok=True)
(a / "README.md").write_text((base / "11369-README.md").read_text())
(a.parent / "README.md").write_text((base / "proofs-README.md").read_text())
diff = subprocess.run(
    ["git", "diff", "--no-index", "--no-color", "a/proofs", "files/proofs"],
    cwd="/srv/lanes/EXP-U57/out/tracker-fix", capture_output=True, text=True,
).stdout
diff = diff.replace("a/a/proofs", "a/proofs").replace("b/files/proofs", "b/proofs")
(out.parent / "tracker-fix.diff").write_text(diff)
print(diff)
