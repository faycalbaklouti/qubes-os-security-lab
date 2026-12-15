Target: QubesOS/qubes-issues#11365 (our own issue), title only.

Old title: Starting a cloned static-IP qube overwrites the running source qube's NetVM firewall rules [bug:low]
New title: Starting a clone of a qube with a manually set IP overwrites the running source qube's NetVM firewall rules [bug:low]

Why: unman (Qubes team member) wrote on 11 Dec that "static IP" is the wrong term ("manually set IP"; all qubes with a netvm have static addresses), and our reply the same minute agreed ("Fair points on both the wording ... and the root cause") but the title was never changed. The [bug:low] suffix stays.

Body: unchanged. unman quoted the phrase "static IP", so the body sentence that uses it stays as written; the rename event keeps the old title visible in the timeline, so his comment still reads correctly.

No comment with it: marmarek's last word (clone copying a manually set IP is intended; duplicates are fine as long as they don't run at the same time) already matches QubesOS/qubes-core-admin#1011, so nothing else is owed on the thread.
