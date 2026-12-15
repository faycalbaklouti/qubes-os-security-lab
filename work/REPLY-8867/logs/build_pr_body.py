import pathlib, re
lane = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/REPLY-8867")
proof = lane / "proof/QubesOS__qubes-core-admin__dom0-home-chown"
sha = "a20963d204f8b77f4859dc74369a9a8a5b65ec62"
base = "https://github.com/faycalbaklouti/qubes-os-security-lab"
pdir = "proofs/QubesOS__qubes-core-admin__dom0-home-chown"
readme = f"{base}/blob/{sha}/{pdir}/README.md"
tested = (proof / "tested-paragraph.md").read_text().strip().replace("<PROOF_URL>", f"[proof and raw logs]({readme})")
shots = (
    "| 4.3.53 | With this PR |\n|---|---|\n"
    f"| ![Qubes Backup wizard on 4.3.53: Failed to get backup summary: insufficient permissions]({base}/raw/{sha}/{pdir}/screenshots/before-4.3.53-wizard-summary.png) "
    f"| ![Qubes Backup wizard with this PR: the backup summary table]({base}/raw/{sha}/{pdir}/screenshots/after-fix-wizard-summary.png) |"
)
traces = (proof / "traces.md").read_text().strip()
unit = (proof / "unit/unit-three-arms.log").read_text()
lint = (proof / "unit/lint-and-unit-branch.log").read_text()
keep = []
for line in unit.splitlines():
    if line.startswith("######## ARM") or re.search(r"^(E +AssertionError|E +Calls:|SUBFAILED|\d+ (failed|passed))", line):
        keep.append(line)
for line in lint.splitlines():
    if re.search(r"^== (black|pylint)|would be left unchanged|rated at|^black exit|^pylint exit|^\d+ passed", line):
        keep.append(line)
unit_trace = "\n".join(keep)
body = pathlib.Path(lane / "drafts/pr-body-template.md").read_text()
body = body.replace("TESTED_PARAGRAPH", tested).replace("SCREENSHOTS", shots).replace("TRACES", traces).replace("UNIT_TRACE", unit_trace)
(lane / "drafts/pr-body.md").write_text(body)
(lane / "drafts/pr-title.txt").write_text("backup: don't chown dom0 home before backup [bug:mid]\n")
print("body chars:", len(body), "visible (before first <details>):", len(body.split("<details>")[0]))
left = [w for w in ("TESTED_PARAGRAPH", "SCREENSHOTS", "TRACES", "UNIT_TRACE", "<PROOF_URL>") if w in body]
print("placeholders left:", left)
print("details open/close:", body.count("<details>"), body.count("</details>"), "fences:", body.count("```"))
