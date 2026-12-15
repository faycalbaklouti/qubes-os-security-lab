import json, os
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
p = f"{Q}/items/USBIP-YL-reply.json"
assert not os.path.exists(f"{Q}/claimed/USBIP-YL-reply"), "claimed meanwhile"
R = "/srv/qubes-lab/runs/completion-20261212"
LD = f"{R}/USBIP-YL-V3"
V2 = f"{R}/USBIP-YL-V2"
for f in ("reply-v3.txt", "planned/recipients.txt", "planned/hsend-command.txt",
          "proof-for-publish/linux__usbip__vhci-iso-in-replies-v3/README.md"):
    assert os.path.exists(f"{LD}/{f}"), f
assert os.path.exists(f"{V2}/proof-for-publish/linux__usbip__vhci-iso-in-replies-v2/README.md")
d = {
 "id": "USBIP-YL-reply",
 "lane": "USBIP-YL-V3",
 "kind": "mail-reply",
 "target": "<7ccbd919dc5e0d24a80668d021598fe6ba091c56.1797253098.git.contact@marulee.dev> (linux-usb, Yongjin Lee, "
           "\"[PATCH v3] usbip: vhci: validate ISO responses before updating URB frames\", 14 Dec 2026 13:00 UTC, "
           "patchwork 15088961)",
 "planned": [f"{LD}/reply-v3.txt", f"{LD}/planned/recipients.txt", f"{LD}/planned/hsend-command.txt"],
 "proof": f"Publish first, in one commit: {LD}/proof-for-publish/linux__usbip__vhci-iso-in-replies-v3/ as tracker "
          f"proofs/linux__usbip__vhci-iso-in-replies-v3/ and {V2}/proof-for-publish/linux__usbip__vhci-iso-in-replies-v2/ "
          "as proofs/linux__usbip__vhci-iso-in-replies-v2/ (the v3 README links ../linux__usbip__vhci-iso-in-replies-v2/ "
          "and ../linux__usbip__vhci-iso-in-replies/; neither the v2 nor the v3 folder is in the tracker yet). v1 proof: "
          "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c1c13a36af684902feb11cc278d31f62ff0a1c72/proofs/"
          "linux__usbip__vhci-iso-in-replies/README.md",
 "not_before": "2026-12-14T14:00:00Z",
 "notes": (
  "Rewritten 14 Dec ~13:20 UTC by lane USBIP-YL-V3 to answer Yongjin Lee's v3 (posted 13:00 UTC). It supersedes "
  "USBIP-YL-V2/reply-v2.txt and USBIP-YL/planned/reply-USBIP-YL.txt: send neither. "
  "Steps: (1) publish the two proof folders above; (2) replace PUBLISH_SHA in reply-v3.txt with that commit; "
  "(3) send with planned/hsend-command.txt (dry run first; In-Reply-To the v3 Message-ID, References v1 then v3, "
  "since v3's own References lists only v1; his To/Cc kept minus our own address). "
  "Content: first the correction (our RFC v2 2/4 breaks his SG ISO IN request, so his patch should be taken instead), "
  "then only results run on v3: QEMU TCG pass on mainline 09a36f3815fa with KASAN, 3 runs per case and build, 66 runs; "
  "both KVM hosts answered CAPACITY WAIT, so there is no KVM pass for v3. Plain text, one link, lines under 72 columns, "
  "no Tested-by/Reviewed-by/Signed-off-by, pseudonym only in From, AI disclosure line as in our earlier linux-usb mails. "
  "Council record: COUNCIL/USBIP-YL-reply-v3/ (round 1 on the plan, then rounds on the text) and "
  "USBIP-YL-V3/council/RESPONSES-*.md; post only if the last round is RESULT: clean and reply-v3.txt is byte-identical "
  "to that round's artifact (see USBIP-YL-V3/SUMMARY.md). "
  "Re-read the live thread before sending: at 13:14 UTC patchwork showed no replies to v3. If a v4, a human reply or a "
  "bot review contradicting the results has appeared, hold or adapt. "
  "Greg Kroah-Hartman's 13 Dec 'Again, no, please stop.' was about our anonymous RFC series; this reply sends no patch "
  "and answers a thread where Yongjin Cc'd us (v2 and v3). Lane recommendation: send once. "
  "not_before = one hour after his post (description skill D5.1). "
  "Kept out of the reply on purpose: the pre-existing KASAN use-after-free in vhci_urb_dequeue() (1 mainline TCG run "
  "here; non-security, not his patch; see USBIP-YL-V2/SUMMARY.md)."
 ),
}
tmp = p + ".tmp"
json.dump(d, open(tmp, "w"), indent=1)
os.replace(tmp, p)
note = (
 "reply-v2.txt is superseded (14 Dec 13:20 UTC): Yongjin Lee posted v3 at 13:00 UTC, and the queue item\n"
 "JUDGE-QUEUE/items/USBIP-YL-reply.json now points at USBIP-YL-V3/reply-v3.txt. Do not send reply-v2.txt.\n"
 "The v2 proof folder here stays valid and is published together with the v3 one (the v3 README links it).\n"
)
open(f"{V2}/SUPERSEDED.txt", "w").write(note)
print(json.dumps(json.load(open(p)), indent=1)[:900])
