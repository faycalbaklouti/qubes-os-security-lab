import hashlib
import json
import pathlib
import subprocess

LANE = "XEN-11325-FOLLOWUP-20261221"
ITEM_ID = "XEN-11325-followup-mail"
R = "/srv/qubes-lab/runs/completion-20261212"
REVIEW = f"{R}/XEN-RECHECK-20261221-rev/REVIEW.md"
QUEUED = f"{R}/JUDGE-QUEUE/items/{ITEM_ID}.json"
LOCAL = pathlib.Path("/srv/lanes") / LANE
ID_2DEC = "<4trRONEgZy4pmQ6phf5jWBtlqi1hUuX1eZF0bUzTtsCI7vA088R0KeSBTtjbBzk3tc6C82ZcW9A7z56H8GNwof6jWNgl4w4Fhyt8cZEhMcc=@proton.me>"
ID_10DEC = "<email>"
SUBJECT = "Xen 4.19.6 / staging Ring -1 & Toolstack Vulnerabilities: ioreq P2M Host-Page UAF (live-verified), HVM Grant Type-Safety Break, vcpu_time UAF & Host Panics (with patches)"
ADVISORY = "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ae2035092bfd9ea28588eb89e33bb2ea83f8b09e/advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md"
COUNCIL_1 = f"{R}/COUNCIL/{ITEM_ID}/round-1"
COUNCIL_2 = f"{R}/COUNCIL/{ITEM_ID}/round-2"
REVIEW_FIRST = "VERDICT: changes"
REVIEW_ITEM1 = "REVIEW ITEM 1: agree"

round1 = json.loads((LOCAL / "tmp/r1/item.json").read_text())
queued_raw = subprocess.run(["ssh", "-o", "BatchMode=yes", "aws", f"cat {QUEUED}"],
                            capture_output=True, check=True).stdout
queued = json.loads(queued_raw)
if {k: v for k, v in queued.items() if k != "notes"} != {k: v for k, v in round1.items() if k != "notes"}:
    raise SystemExit("the queued item changed beyond its notes; not rebuilding")
if not queued["notes"].startswith(round1["notes"]):
    raise SystemExit("the queued notes no longer start with the round-1 notes; not rebuilding")
judge_text = queued["notes"][len(round1["notes"]):]

mail_sha = hashlib.sha256((LOCAL / "mail.txt").read_bytes()).hexdigest()
facts_sha = hashlib.sha256((LOCAL / "FACTS.md").read_bytes()).hexdigest()

notes = " ".join([
    "Security follow-up mail, no patch. Grounds, from the fact sheet: the attacker is a compromised QEMU in the device-model stub domain of an HVM qube;",
    "the boundary crossed is the isolation between qubes, because the legacy ioreq page goes back into the guest's physical memory map after Xen has freed it;",
    "the precondition is an HVM qube, and Qubes OS runs every HVM device model in a stub domain, with default qubes such as sys-net and sys-usb being HVM qubes;",
    "what was shown is a live, end-to-end read and write across qubes through the freed page on Qubes OS 4.3.2 nested in KVM.",
    "Revision 2 (21 Dec, attempt 3, anthropic/claude-opus-5-5) answers the mail judge's hold of 05:03 UTC.",
    "This lane didn't open the hold note or the verdict: the orchestrator's resume note relayed both points as errors in the fact sheet it gave this lane, and FACTS.md now carries its two corrections.",
    "First, the public-since line now reads as the note gives it: QubesOS/qubes-issues#11325 public since 2 Dec 2026, and the xen-devel post since 11 Dec 2026.",
    "The mail now says the bug has been public on the Qubes tracker since 2 Dec and on xen-devel since 11 Dec, with the Qubes issue link listed first.",
    f"Second, the Subject is 'Re: ' plus the original report's full subject from our Sent folder, as the note gives it, unchanged: '{SUBJECT}'.",
    f"Fact sheet: {R}/{LANE}/FACTS.md (sha256 {facts_sha}): the brief's sheet with WRITER_MODEL = Claude Opus 5.5 and CRITIC_MODEL = GPT 6.3 Astra, and with those two lines replaced as the resume note says.",
    "The round-1 sheet and mail are kept beside it as FACTS.round1.md and mail.round1.txt, outside planned/.",
    "Every line of the mail comes from that sheet; the lane read no proof, advisory, log, source file, other lane folder or earlier mail.",
    "To: security@xenproject.org only, no Cc (source: the fact sheet's first line).",
    f"Threading (source: the fact sheet's first line): In-Reply-To: {ID_10DEC} (our 10 Dec follow-up); References: {ID_2DEC} {ID_10DEC} (the 2 Dec report first).",
    f"Recheck review gate: the ITEM 1 line of {REVIEW}, read at 02:57 UTC in attempt 2 and quoted verbatim, reads \"{REVIEW_ITEM1}\". Its first line reads \"{REVIEW_FIRST}\".",
    "The orchestrator's resume note (21 Dec, about 02:5x UTC) says that overall verdict concerns items 5, 26, 47, 48, 54 and 60, not item 1, and that the review lane's STATUS file reads 'done: VERDICT changes, 6 disagreements'; this lane read only the two lines quoted here, and revision 2 didn't read them again.",
    "Text: prose_writer.py on claude-opus-5-5, then a revision by this lane (claude-opus-5-5) to the brief's limits (Subject first, 8 sentences, no-embargo sentence and public links in the first paragraph) and to the fact sheet's wording.",
    "Revision 2 by this lane (anthropic/claude-opus-5-5) changed only the Subject and the public-since sentence before council round 2.",
    "The four security grounds are in the mail's second paragraph, after the no-embargo sentence and the public links, which the brief asks to put near the top.",
    f"Council round 1 ({COUNCIL_1}), on the round-1 text: clean; openai/gpt-6.3-astra did the cut pass (8 cuts) and the reader pass (0 open points). 7 cuts kept; cut 3 reverted because 'can put the legacy ioreq page back in' made QEMU the one that maps the page, while the fact sheet says QEMU triggers it.",
    f"Council round 2 ({COUNCIL_2}), on the revised text with FACTS.md as context: clean; openai/gpt-6.3-astra did the cut pass (3 cuts) and the reader pass (0 open points).",
    "Cuts 2 and 3 taken as written; cut 1 taken in its words but joined back into one sentence, because its split into three sentences gives the mail 10 sentences against the brief's limit of 8.",
    "The final text differs from round 2's cut-mail.txt only in that join. RESPONSES.md is in both round folders.",
    "style-check --kind mail on the final text, with and without --repo xen-project/xen: 0 FAIL, 4 WARN, each answered in the lane's NOTES.md:",
    "S11 parenthetical on the Subject (the original subject, kept unchanged); S6 long_sentence and W12 possessive on the sentence from cut 2 (taken as written; splitting it would push the mail past 8 sentences);",
    "S6 long_sentence on the 16 Dec sentence (14 of its 31 words are the quoted report title).",
    "The fact sheet says the mailbox showed no reply to either message on 21 Dec 2026; please check the mailbox again before sending.",
    f"Duplicate check (file names and grep -l only, rerun 21 Dec 02:57 UTC): the only JUDGE-QUEUE file that names {ID_10DEC} is held/XEN-11325-RFC.md, from the held xen-devel RFC item, and no item named after this follow-up existed.",
    "Revision 2 keeps the same id and adds no new item.",
    f"Proof: the advisory permalink {ADVISORY}, already public; the text has no PROOF_URL placeholder and nothing needs publishing, so proof_author_lane, proof_placeholders_replaced and proof_published_from are left out.",
    "The text the mail judge added to these notes at 05:03 UTC follows unchanged.",
])
notes += judge_text if judge_text[:1].isspace() else " " + judge_text

item = dict(round1, mail_sha256=mail_sha, council=COUNCIL_2, notes=notes)
item["models"] = dict(round1["models"], **{
    "text, revision 2 after the mail judge's hold (attempt 3)": "anthropic/claude-opus-5-5",
    "council round 2, cut and reader": "openai/gpt-6.3-astra",
    "council round 2 responses, copy to the lab host and queue item update (attempt 3)": "anthropic/claude-opus-5-5",
})

out = LOCAL / f"{ITEM_ID}.json"
out.write_text(json.dumps(item, indent=2, ensure_ascii=False) + "\n")
print("WROTE", out, "mail_sha256", mail_sha)
print("QUEUED_SHA256", hashlib.sha256(queued_raw).hexdigest())
