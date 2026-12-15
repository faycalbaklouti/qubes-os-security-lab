import re
from pathlib import Path

W = Path("/srv/lanes/EXP-U14-VER-R2/work")
OUT = W / "out"
PROOFS = OUT / "proof-for-publish"
REPO = "https://github.com/faycalbaklouti/qubes-os-security-lab"


def keep_report_lines(text):
    keep, on = [], False
    for line in text.splitlines():
        if line.startswith("=== "):
            on = line.startswith("=== settings-dvm") or line.startswith("=== issue-10754")
        if line.startswith("qubes-desktop-linux-manager-"):
            keep.append(line)
            continue
        if not on:
            continue
        line = line.replace("/home/user/exp-u14-r2/", "")
        if re.match(r"^(=== |\s*\$ |\s*widget state after)", line) or "in templates=" in line:
            keep.append(line[:200])
        elif "qubesd events received" in line and "template_for_dispvms" in line:
            keep.append(line[:200] + (" ..." if len(line) > 200 else ""))
    return "\n".join(keep)


def render(tpl_name, folder, out_name):
    text = (OUT / tpl_name).read_text()
    text = text.replace("PROOF_RAW", f"{REPO}/raw/TRACKER_SHA/proofs/{folder}")
    text = text.replace("PROOF_BLOB", f"{REPO}/blob/TRACKER_SHA/proofs/{folder}")

    def full(m):
        body = (PROOFS / folder / m.group(1)).read_text().rstrip()
        assert "```" not in body, m.group(1)
        return body

    def lines(m):
        return keep_report_lines((PROOFS / folder / m.group(1)).read_text())

    text = re.sub(r"\{\{F ([^}]+)\}\}", full, text)
    text = re.sub(r"\{\{L ([^}]+)\}\}", lines, text)
    assert "{{" not in text and "PROOF_" not in text
    (OUT / "planned").mkdir(exist_ok=True)
    (OUT / "planned" / out_name).write_text(text)
    print(out_name, len(text), "characters")


render("tpl-pr-5554.md", "QubesOS__qubes-manager__settings-pci-strict-reset-5554", "pr-5554-body.md")
render("tpl-pr-8753.md", "QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753", "pr-8753-body.md")
render("tpl-comment-10754.md", "QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754", "comment-10754.md")
