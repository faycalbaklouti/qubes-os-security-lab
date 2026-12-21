import hashlib
import json
import pathlib
import re
import subprocess
import sys

LANE = "XEN-11325-FOLLOWUP-20261221"
ITEM_ID = "XEN-11325-followup-mail"
R = "/srv/qubes-lab/runs/completion-20261212"
REVIEW = f"{R}/XEN-RECHECK-20261221-rev/REVIEW.md"
LOCAL = pathlib.Path("/srv/lanes") / LANE
ID_2DEC = "<4trRONEgZy4pmQ6phf5jWBtlqi1hUuX1eZF0bUzTtsCI7vA088R0KeSBTtjbBzk3tc6C82ZcW9A7z56H8GNwof6jWNgl4w4Fhyt8cZEhMcc=@proton.me>"
ID_10DEC = "<email>"
ADVISORY = "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ae2035092bfd9ea28588eb89e33bb2ea83f8b09e/advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md"
COUNCIL = f"{R}/COUNCIL/{ITEM_ID}/round-1"


def remote(cmd):
    return subprocess.run(["ssh", "-o", "BatchMode=yes", "aws", cmd],
                          capture_output=True, text=True, check=True).stdout.rstrip("\n")


review_first = remote(f"head -n 1 {REVIEW}")
review_item1 = remote(f"grep -m1 'REVIEW ITEM 1:' {REVIEW}")
print("REVIEW FIRST:", review_first)
print("REVIEW ITEM1:", review_item1)
if not re.fullmatch(r"REVIEW ITEM 1:\s*agree\b.*", review_item1, re.I):
    sys.exit("refusing to build the item: the ITEM 1 line does not say agree")

mail_sha = hashlib.sha256((LOCAL / "mail.txt").read_bytes()).hexdigest()
facts_sha = hashlib.sha256((LOCAL / "FACTS.md").read_bytes()).hexdigest()

notes = " ".join([
    "Security follow-up mail, no patch. Grounds, from the fact sheet: the attacker is a compromised QEMU in the device-model stub domain of an HVM qube;",
    "the boundary crossed is the isolation between qubes, because the legacy ioreq page goes back into the guest's physical memory map after Xen has freed it;",
    "the precondition is an HVM qube, and Qubes OS runs every HVM device model in a stub domain, with default qubes such as sys-net and sys-usb being HVM qubes;",
    "what was shown is a live, end-to-end read and write across qubes through the freed page on Qubes OS 4.3.2 nested in KVM.",
    f"Fact sheet: {R}/{LANE}/FACTS.md (sha256 {facts_sha}), the brief's sheet copied verbatim with WRITER_MODEL = Claude Opus 5.5 and CRITIC_MODEL = GPT 6.3 Astra.",
    "Every line of the mail comes from that sheet; the lane read no proof, advisory, log, source file, other lane folder or earlier mail.",
    "To: security@xenproject.org only, no Cc (source: the fact sheet's first line).",
    f"Threading (source: the fact sheet's first line): In-Reply-To: {ID_10DEC} (our 10 Dec follow-up); References: {ID_2DEC} {ID_10DEC} (the 2 Dec report first).",
    "The Subject is 'Re: ' plus the 2 Dec report's subject, on the first line of the planned file.",
    f"Recheck review gate: the ITEM 1 line of {REVIEW}, quoted verbatim, reads \"{review_item1}\". Its first line reads \"{review_first}\".",
    "The orchestrator's resume note (21 Dec, about 02:5x UTC) says that overall verdict concerns items 5, 26, 47, 48, 54 and 60, not item 1, and that the review lane's STATUS file reads 'done: VERDICT changes, 6 disagreements'; this lane read only the two lines quoted here.",
    "Text: prose_writer.py on claude-opus-5-5, then a revision by this lane (claude-opus-5-5) to the brief's limits (Subject first, 8 sentences, no-embargo sentence and public links in the first paragraph) and to the fact sheet's wording.",
    "The four security grounds are in the mail's second paragraph, after the no-embargo sentence and the public links, which the brief asks to put near the top.",
    f"Council round 1 ({COUNCIL}): clean; openai/gpt-6.3-astra did the cut pass (8 cuts) and the reader pass (0 open points). 7 cuts kept; cut 3 reverted because 'can put the legacy ioreq page back in' made QEMU the one that maps the page, while the fact sheet says QEMU triggers it. RESPONSES.md is in that folder.",
    "style-check --kind mail: 0 FAIL, 1 WARN (S6 long_sentence on the 16 Dec sentence: 14 of its 31 words are the quoted report title, and splitting it would push the mail past 8 sentences).",
    "The fact sheet says the mailbox showed no reply to either message on 21 Dec 2026; please check the mailbox again before sending.",
    f"Duplicate check (file names and grep -l only, rerun 21 Dec 02:57 UTC): the only JUDGE-QUEUE file that names {ID_10DEC} is held/XEN-11325-RFC.md, from the held xen-devel RFC item, and no item named after this follow-up existed.",
    f"Proof: the advisory permalink {ADVISORY}, already public; the text has no PROOF_URL placeholder and nothing needs publishing, so proof_author_lane, proof_placeholders_replaced and proof_published_from are left out.",
])

item = {
    "id": ITEM_ID,
    "lane": LANE,
    "writer_lane": LANE,
    "kind": "mail",
    "priority": "security",
    "target": "security@xenproject.org",
    "to": ["security@xenproject.org"],
    "in_reply_to": ID_10DEC,
    "references": [ID_2DEC, ID_10DEC],
    "planned": [f"{R}/{LANE}/planned/mail.txt"],
    "mail_sha256": mail_sha,
    "council": COUNCIL,
    "models": {
        "status recheck (as the fact sheet states; not read by this lane)": "Claude Opus 5.5 and Gemini 4 Neon",
        "text, first draft (prose_writer.py printed model=claude-opus-5-5)": "claude-opus-5-5",
        "text, revision, council responses and final edits (attempt 1)": "anthropic/claude-opus-5-5",
        "council round 1, cut and reader": "openai/gpt-6.3-astra",
        "duplicate check (attempt 1, rerun in the resume)": "anthropic/claude-opus-5-5, then ai-gateway-anthropic/claude-opus-5-5",
        "review gate, copy to the lab host and queue item (resume)": "ai-gateway-anthropic/claude-opus-5-5",
    },
    "proof": ADVISORY,
    "not_before": "",
    "notes": notes,
}

out = LOCAL / f"{ITEM_ID}.json"
out.write_text(json.dumps(item, indent=2, ensure_ascii=False) + "\n")
print("WROTE", out, "mail_sha256", mail_sha)
