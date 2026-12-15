#!/usr/bin/env python3
import datetime
import hashlib
import json
import sys

RUNS = "/srv/qubes-lab/runs/completion-20261212"
LANE = f"{RUNS}/XEN-11325-RFC"
last_round, reviewers_line, council_line = sys.argv[1], sys.argv[2], sys.argv[3]


def sha(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


mail_sha = sha("mail.txt")
send_sha = sha("send-command.txt")
if sha(f"/srv/lanes/council/XEN-11325-RFC/round-{last_round}/inputs/mail.txt") != mail_sha:
    sys.exit("mail.txt differs from the artifact of the last council round")

notes = " || ".join([
    "SECURITY GROUNDS: the attacker is code in a device-model stub domain (in Qubes OS sys-net-dm or "
    "sys-usb-dm), that is a guest that first took over its QEMU. It controls the DMOP ioreq-server calls "
    "for its target HVM and XENMEM_decrease_reservation on the target's legacy ioreq GFN. It crosses "
    "Xen's page ownership, the boundary meant to contain a stub domain: a host page Xen has freed stays "
    "mapped read/write in the target's P2M and IOMMU tables, so the target reaches the memory of "
    "whichever domain gets the frame next. Precondition: an HVM with a stub domain, the Qubes OS default "
    "for sys-net and sys-usb; getting code into the stub domain was not part of the test (the lab gave "
    "the test root there). Shown: live on Qubes OS 4.3.2 with xen-hypervisor-4.19.6-6 in a nested lab, "
    "sys-usb read and wrote a marker in sys-net's memory through the freed page (tracker trace 23); the "
    "dom0 step needed lab assistance; a Xen 4.19.6 build with the fix showed no stale mapping (trace "
    "33). Xen staging was checked by code reading and commit history only. Xen's own AGENTS.md (section "
    "5.1 at 8deb1ca947a0) counts a trigger that needs a stub domain's privileges over its target as an "
    "ordinary bug handled in public; QubesOS/qubes-issues#11325 carries [sec:high]. The note takes no "
    "position on that",

    "WHAT THIS IS: a three-sentence reply in our private thread with security@xenproject.org saying that "
    "the ioreq P2M bug is public (QubesOS/qubes-issues#11325 since 2 Dec; sent to xen-devel on 11 Dec, "
    "msg00877) and that no embargo is asked. It carries no patch. The user asked for it: \"send to xen devel "
    "or specify in security ml that it's public info\", \"no embargo for our findings\"",

    "DUPLICATE CHECK: no new xen-devel post was prepared, because our \"[RFC PATCH] x86/ioreq: prevent "
    "mapping freed page into guest P2M\" was sent there on 11 Dec and archived on 12 Dec "
    "(https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00877.html, Message-ID "
    "<179702194587.2145632.16535361742872397876@proton.me>, no follow-up up to msg01143 on 15 Dec 10:22 "
    "UTC). No earlier queue item, done or held record covers this note. The note itself may repeat our "
    "10 Dec report: the 9 Dec draft behind it and the tracker advisory both say \"no embargo "
    "requested\", but the sent text is only in the Sent folder, so step 3 of the send command decides",

    f"SEND: exactly {LANE}/mail.txt (sha256 {mail_sha}), the artifact of council round {last_round}, "
    f"after the checks in {LANE}/send-command.txt (sha256 {send_sha}): step 0 the advisories published "
    "on 15 Dec 12:00 UTC, steps 1 to 3 the mailbox (hold if either earlier report already said the bug "
    "is public, which is the expected outcome), step 4 the xen-devel thread, step 5 threading under our "
    "10 Dec mail, step 6 dry run and send. The Subject in the file is a placeholder that the command "
    "replaces with the 10 Dec mail's exact subject; never send it as it is",

    "HEADERS AND SOURCES: From faycalbaklouti <uugzozefng@proton.me> (AGENTS.md section 7 identity). To "
    "security@xenproject.org only, no Cc (the address of the Xen Security Team in Xen's security policy, "
    "https://xenproject.org/about/security-policy/, and of our reports of 2 and 10 Dec per "
    f"{RUNS}/F-mail-ledger/mail-ledger.json). In-Reply-To and Subject come from our 10 Dec 03:21:11 UTC "
    "mail in the Sent folder; this lane has no mailbox, so both are filled in by the judge",

    "NOT_BEFORE is a real dependency, not a fixed wait: XSA-533, XSA-534 and XSA-536 to XSA-541 are "
    "embargoed until 15 Dec 12:00 UTC and their content is unknown. If one of them covers this bug the "
    "note is pointless, so it must not go out before they are published",

    "NOT IN THIS ITEM: no patch and no report without a patch for xen-devel (the bug is already "
    "described there, and the brief says not to post it again), no proof folder (the note links two "
    "pages that are already public), nothing new built or booted",

    council_line,
])

item = {
    "id": "XEN-11325-RFC",
    "lane": "XEN-11325-RFC",
    "kind": "mail",
    "target": "security@xenproject.org, as a reply in our private thread: the parent is our mail of "
              "2026-12-10 03:21:11 UTC (subject starts \"Re: Xen 4.19.6 / staging\", ends \"(ioreq)\"); "
              "its Message-ID is only in the Sent folder",
    "planned": [f"{LANE}/mail.txt"],
    "proof": "",
    "not_before": "2026-12-15T13:00:00Z",
    "notes": notes,
    "headers": {
        "From": "faycalbaklouti <uugzozefng@proton.me>",
        "To": ["security@xenproject.org"],
        "Cc": [],
        "Subject": "the exact subject of our 10 Dec 03:21:11 UTC mail (send-command.txt step 5)",
        "In-Reply-To": "the Message-ID of our 10 Dec 03:21:11 UTC mail (send-command.txt step 5)",
    },
    "send_command": f"{LANE}/send-command.txt",
    "send_command_sha256": send_sha,
    "council": f"{RUNS}/COUNCIL/XEN-11325-RFC/",
    "council_last_round": f"round-{last_round}",
    "author_model": "anthropic/claude-fable-5-2",
    "text_lane": "XEN-11325-RFC",
    "text_sha256": mail_sha,
    "models": {
        "fact check": "Claude Fable 5.2 (14 Dec: msg00877, the list index, staging; 15 Dec: the re-checks) "
                      "and Claude Opus 5.5 (14 Dec, after Fable declined a turn; 15 Dec 10:22 UTC, the last re-check)",
        "text": "Claude Opus 5.5 wrote the first text on 14 Dec; Claude Fable 5.2 rewrote it on 15 Dec "
                "(the text that is sent)",
        "review": reviewers_line,
        "disclosure_line": open("mail.txt", encoding="utf-8").read().rstrip("\n").splitlines()[-1],
    },
    "updated": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
}
json.dump(item, open("XEN-11325-RFC.json", "w", encoding="utf-8"), indent=1, ensure_ascii=False)
open("XEN-11325-RFC.json", "a", encoding="utf-8").write("\n")
print("wrote XEN-11325-RFC.json; notes chars:", len(notes), "text_sha256:", mail_sha)
