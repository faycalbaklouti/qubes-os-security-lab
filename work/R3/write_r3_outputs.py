import json, os, time

BASE = "/srv/qubes-lab/runs/completion-20261212/R3"
JQ_ITEMS = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items"
os.makedirs(f"{BASE}/drafts", exist_ok=True)

gh_data = json.load(open(f"{BASE}/github-raw.json"))
nntp_data = json.load(open(f"{BASE}/nntp-replies.json"))

# 1. Draft reply for QubesOS/qubes-issues#11402
draft_11402 = """I went through those seven backup issues and opened three PRs: QubesOS/qubes-core-admin#1024 for #9739, QubesOS/qubes-core-admin#1025 for #9963, #8618, and #9256, and QubesOS/qubes-core-admin#1026 for #8481.

I also posted root-cause notes on #10558 (`--ignore-missing` has no fallback when `default_template` is unset) and #8867 (`chown -R` fails on immutable files in dom0 `$HOME`). I left #4493 alone since the thread already traced those `scrypt` errors to hardware or microcode corruption.

Written with AI assistance.
"""
p_11402 = f"{BASE}/drafts/qubes-issues-11402-reply.md"
open(p_11402, "w").write(draft_11402)

# 2. Draft reply for freedomofpress/securedrop-workstation#2070
draft_2070 = """Opened #2071 with the fix, plus UTF-8 path decoding for `qubes.SelectDirectory` and a live Qubes 4.3 dom0 test.

Written with AI assistance.
"""
p_2070 = f"{BASE}/drafts/securedrop-workstation-2070-reply.md"
open(p_2070, "w").write(draft_2070)

# 3. usbip-review-notes.md (for orchestrator / tracker maintenance; never repost unsigned patches to linux-usb)
usbip_notes = """# Linux `usbip` mailing-list replies and kernel-source verification (2026-12-12)

## 1. Maintainer rejection on `linux-usb` — Class (e), no reply queued

Greg Kroah-Hartman (`gregkh@linuxfoundation.org`) replied twice on `2026-12-12` at `16:07 UTC` to `[RFC PATCH v2 0/4..4/4] usbip: fix residual wire length, ISO and flag checks` (`<179705376184.2692759.3157093445238577862@proton.me>`):

- `<2026121254-aversion-itinerary-3170@gregkh>` (`16:07:16 UTC`, on `v2 4/4`, NNTP `org.kernel.vger.linux-usb:139561`):
  > Sorry, but no, this is not how kernel development works at all.
- `<2026121222-prism-refining-4f02@gregkh>` (`16:07:47 UTC`, on `v2 0/4`, NNTP `org.kernel.vger.linux-usb:139562`):
  > Nope, not allowed at all for obvious reasons. Please follow our rules, there's no reason not to.

Action under `REVIEW-RULES.md` item 4 and `AGENTS.md` rule 7a:
- Record as class `(e)` (maintainer declined anonymous unsigned contribution lacking a real-name DCO `Signed-off-by:`).
- Do **not** reply, argue, or repost unsigned `usbip` patches to `linux-usb`.
- Surface to the user/orchestrator: upstream Linux `usbip` submission is blocked on the kernel's real-name DCO requirement unless a known-identity contributor signs off independently.

Raw archived messages on AWS:
- `/srv/qubes-lab/runs/completion-20261212/R3/mail-archives/nntp-org.kernel.vger.linux-usb-139561-2026121254-aversion-itinerary-3170@gregkh.eml`
- `/srv/qubes-lab/runs/completion-20261212/R3/mail-archives/nntp-org.kernel.vger.linux-usb-139562-2026121222-prism-refining-4f02@gregkh.eml`

## 2. Automated `sashiko-bot@kernel.org` reviews — verified against Linux kernel source

`sashiko-bot@kernel.org` posted automated reviews on `usbip v2` (`13:59-14:03 UTC`, NNTP `#139538..#139541`) and on the second series `[RFC PATCH 0/4..4/4] usbip: fix use-after-free and cleanup bugs in stub and vhci` (`18:48-18:53 UTC`, NNTP `#139589..#139592`). No mail reply is owed to the bot (and reposting to `linux-usb` is off the table per section 1), so we verified every non-DCO technical point against `drivers/usb/` in `/srv/qubes-lab/runs/full-tcb-proof-20261210/track-14/linux-src` for tracker maintenance (`patches/verified/linux-usbip-v2/` and `proofs/linux__usbip__stub-rx-vhci-four-fixes/`):

1. **`usbip v2 2/4` commit message example (`<sashiko-outbox-265620@kernel.org>`, Low) — CONFIRMED (commit text only):**
   `proc_do_submiturb()` in `drivers/usb/core/devio.c:1742-1744` rejects `uurb->number_of_packets > 128` with `-EINVAL`. The `u64` accumulator fix in `usbip_recv_iso()` is still valid for kernel-driver ISO URBs (`USBIP_MAX_ISO_PACKETS`) and crafted wire `CMD_SUBMIT` PDUs, not `usbfs`.
2. **`stub-rx-vhci 3/4` (`stub_rx.c` `err_urb:`, `<sashiko-outbox-265920@kernel.org>`, Medium) — CONFIRMED (standalone patch interaction):**
   In the `!support_sg` `for_each_sg()` loop, `usbip_pack_pdu()` translates a peer's `USBIP_URB_FREE_BUFFER` into `URB_FREE_BUFFER` (`usbip_common.c:393`) and sets `priv->urbs[i]->transfer_buffer = sg_virt(sg)`. Without `usbip v2 3/4` applied first, if `usb_alloc_urb()` fails on iteration `i > 0`, `usb_free_urb()` in `err_urb:` calls `kfree(sg_virt(sg))` on `sgl_alloc()` pages before `sgl_free(sgl)`. Fix for tracker patch: clear `priv->urbs[i]->transfer_buffer = NULL;` (or `&= ~URB_FREE_BUFFER`) before `usb_free_urb()`.
3. **`stub-rx-vhci 4/4` (`vhci_hcd.c` `vhci_giveback_unlinked_urbs()`, `<sashiko-outbox-265927@kernel.org>`, Medium/Low) — CONFIRMED:**
   - `vhci_tx.c:91-92` sets `URB_DMA_MAP_SG` when `urb->num_sgs != 0` without DMA-mapping `urb->sg`, and `vhci_rx.c:98-99` clears `URB_DMA_MAP_SG` before `usb_hcd_giveback_urb()`. Giving back an SG URB from `vdev->priv_rx` without `if (urb->num_sgs) urb->transfer_flags &= ~URB_DMA_MAP_SG;` leaves `URB_DMA_MAP_SG` set for `usb_hcd_unmap_urb_for_dma()`. (Pre-existing `vhci_cleanup_unlink_list()` has the same omission.)
   - `vhci_urb_enqueue()` (`vhci_hcd.c:835-840`) keeps IRQs disabled across `usb_hcd_giveback_urb()` (`spin_unlock(&vhci->lock)` inside `spin_lock_irqsave`), whereas `vhci_cleanup_unlink_list()` (`vhci_hcd.c:1008-1010`) and our new helper used `spin_unlock_irqrestore`. Splicing unlinked `vhci_priv` entries onto a local `LIST_HEAD` with `list_for_each_entry_safe()` in one pass and keeping IRQs disabled across `usb_hcd_giveback_urb()` fixes both the atomic-giveback contract and the `O(N * M)` `goto restart` rescan.
4. **`stub-rx-vhci 1/4` (`stub_rx.c` `stub_recv_cmd_unlink()`, `<sashiko-outbox-265923@kernel.org>`, Medium) — CONFIRMED (hardening improvement):**
   `kmalloc_objs(*urbs, nr_urbs, GFP_ATOMIC)` under `sdev->priv_lock` can fail under memory pressure on large split-SG requests and trigger `SDEV_EVENT_ERROR_MALLOC` (`SDEV_ST_ERROR`). Using a single-URB stack pointer when `nr_urbs == 1` (or refcounting `stub_priv`) avoids `GFP_ATOMIC` failure on the common path.
"""
open(f"{BASE}/usbip-review-notes.md", "w").write(usbip_notes)

# 4. Write JUDGE-QUEUE manifests
m_11402 = {
    "id": "R3-qubes-issues-11402-backup-followup",
    "lane": "R3",
    "kind": "reply",
    "target": "QubesOS/qubes-issues#11402",
    "planned": [p_11402],
    "proof": "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6220886/proofs/QubesOS__qubes-core-admin-client__545/README.md",
    "not_before": "",
    "notes": "Closes the loop on @ben-grande's 2026-12-12T17:59:15Z invitation ('Diagnose and PR to the mentioned issues are welcome.', https://github.com/QubesOS/qubes-issues/issues/11402#issuecomment-7656978121) answering our 17:43Z list (#9739, #8481, #9256, #9963, #10558, #8867, #4493). None of the subsequently opened PRs/comments cross-referenced #11402. Links verified live: QubesOS/qubes-core-admin#1024 (Fixes #9739), QubesOS/qubes-core-admin#1025 (Fixes #8618, #9963, addresses #9256 KeyError), QubesOS/qubes-core-admin#1026 (Fixes #8481), diagnosis comments https://github.com/QubesOS/qubes-issues/issues/10558#issuecomment-7659662820 and https://github.com/QubesOS/qubes-issues/issues/8867#issuecomment-7659663119, plus one sentence noting #4493 was traced in-thread to hardware/microcode corruption. Drafted by gemini-4-carbon in plain 2-paragraph prose; needs Opus 5.5 clarity check before posting."
}

m_2070 = {
    "id": "R3-securedrop-workstation-2070-pr-link",
    "lane": "R3",
    "kind": "reply",
    "target": "freedomofpress/securedrop-workstation#2070",
    "planned": [p_2070],
    "proof": "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dd8fe1cf9258ba21bd77fe9bac3814059a084d53/proofs/freedomofpress__securedrop-workstation__2071/README.md",
    "not_before": "",
    "notes": "Answers @legoktm's direct question on 2026-12-11T20:45:05Z ('Thanks @faycalbaklouti, do you mind opening a PR with your proposed patch?', https://github.com/freedomofpress/securedrop-workstation/issues/2070#issuecomment-7634283167). PR freedomofpress/securedrop-workstation#2071 (Fixes #2070, CI 4/4 green, live bare-metal Qubes 4.3 dom0 proof dd8fe1cf) was opened 67 min later at 21:52Z, creating a timeline cross-reference, but no text reply was ever posted on #2070 and #2071 sits in REVIEW_REQUIRED with 0 comments/reviews 26h later. Re-read #2070 and #2071 live before posting; skip if a maintainer has already reviewed #2071. Drafted by gemini-4-carbon; needs Opus 5.5 clarity check before posting."
}

open(f"{JQ_ITEMS}/{m_11402['id']}.json", "w").write(json.dumps(m_11402, indent=2) + "\n")
open(f"{JQ_ITEMS}/{m_2070['id']}.json", "w").write(json.dumps(m_2070, indent=2) + "\n")

# 5. Build comprehensive sweep.md covering every PR, issue, and mail thread
MV2_MAP = {
    "palainp/qubes-mirage-dnshole#13": "MV2-mirage-dnshole-13 (not_before 2026-12-13T15:00:00Z)",
    "mirage/qubes-mirage-firewall#242": "MV2-mirage-firewall-242 (not_before 2026-12-13T15:00:00Z)",
    "mirage/mirage-qubes#84": "MV2-mirage-qubes-84 (not_before 2026-12-13T15:00:00Z)",
    "reynir/qubes-mirage-ssh-agent#20": "MV2-mirage-ssh-agent-20 (not_before 2026-12-13T15:00:00Z)",
}

lines = []
lines.append("# Lane R3 Review-Response Sweep (`sweep.md`)\n")
lines.append(f"Generated UTC: `{gh_data['fetched_utc']}` (data: `github-raw.json`, `nntp-replies.json`, `mail-archives/`)\n")
lines.append("Classes (`REVIEW-RULES.md`): `(a)` maintainer asked for a change, `(b)` unanswered maintainer/user question, `(c)` CI failure caused by our change, `(d)` merge conflict, `(e)` maintainer rejected/closed/redirected, `(f)` nothing pending.\n")

# Section 1: Open Non-QubesOS PRs
lines.append("## 1. Open Non-QubesOS Pull Requests (30 in scope; 7 unrelated skipped)\n")
lines.append("Skipped unrelated repos per brief: " + ", ".join(f"`{x}`" for x in gh_data["skipped_unrelated_open_prs"]) + ".\n")
lines.append("| PR | Head / Mergeability | Class | Evidence (reviews / comments / CI) | Action queued |")
lines.append("|---|---|---|---|---|")

for p in sorted(gh_data["open_prs"], key=lambda x: (x["repo"].lower(), x["number"])):
    key = f"{p['repo']}#{p['number']}"
    v = p["view"]
    head = (v.get("headSha") or "")[:8]
    mstate = f"{v.get('mergeable')}/{v.get('mergeState')}"
    cc = p.get("commit_checks", {}).get("items", [])
    revs = p.get("reviews", {}).get("reviews") or p.get("reviews", {}).get("items") or []
    thrs = p.get("reviews", {}).get("threads") or []
    cmts = p.get("comments", [])

    if key in MV2_MAP:
        ev = f"Skipped per brief (`{MV2_MAP[key]}` already in `JUDGE-QUEUE/items/`)"
        if key == "palainp/qubes-mirage-dnshole#13":
            ev += "; @palainp 10:05Z review answered 13:29Z ([discussion_r4898691161](https://github.com/palainp/qubes-mirage-dnshole/pull/13#discussion_r4898691161)); Actions `action_required`"
        elif cc:
            ev += f"; CI `{cc[0].get('conclusion')}` ([check]({cc[0].get('detailsUrl') or cc[0].get('url')}))"
        act = f"Skip (`{MV2_MAP[key].split()[0]}`)"
    elif key == "mirage/qubes-mirage-firewall#241":
        ev = "@palainp [09:27Z comment](https://github.com/mirage/qubes-mirage-firewall/pull/241#issuecomment-7649140262) (`Randomconv`) addressed in `48746c83` + [12:36Z reply](https://github.com/mirage/qubes-mirage-firewall/pull/241#issuecomment-7651694789); CI 2/2 `success`"
        act = "None (already answered)"
    elif key == "ben-grande/qusal#148":
        ev = "@ben-grande 11 Dec 21:41-21:47Z 4 threads: 3 addressed in `5d329b7a` + [08:17Z replies](https://github.com/ben-grande/qusal/pull/148#discussion_r4897693808), 4th is ['will have to check it later'](https://github.com/ben-grande/qusal/pull/148#discussion_r4894348888); fork Actions `action_required`"
        act = "None (awaiting maintainer)"
    elif key == "BawdyAnarchist/quBSD#14":
        ev = "Rebased to `286891d5` by `JQ10` (`QUBSD-14-pr14-rebase`); upstream +8 commits (`135e3809`, incl. `d2f7fdf4` `/compat` symlink guard) do not touch `xephyr-xclip.c`, still `MERGEABLE`/`CLEAN`; 0 reviews/comments"
        act = "None"
    elif key == "arkenoi/qubes-win-idd-driver#11":
        ev = "0 reviews/comments; upstream +13 commits (`93bf8985`) have 0 file overlap; fork Actions [run 48931000419](https://github.com/arkenoi/qubes-win-idd-driver/actions/runs/48931000419) `action_required`"
        act = "None"
    elif key == "v4l2loopback/v4l2loopback#685":
        ev = "0 human reviews; [Codacy check](https://github.com/v4l2loopback/v4l2loopback/pull/685#issuecomment-7651481661) `success` (0 issues); fork Actions [run 48973521557](https://github.com/v4l2loopback/v4l2loopback/actions/runs/48973521557) `action_required`"
        act = "None"
    elif key == "freedomofpress/securedrop-workstation#2071":
        ev = "0 reviews/comments (`REVIEW_REQUIRED`); CI 4/4 `success` ([run 48883541323](https://github.com/freedomofpress/securedrop-workstation/actions/runs/48883541323/job/150346793457))"
        act = "None on PR (reply queued on #2070)"
    elif key == "codewhitesec/qubes-keepass#14":
        ev = "0 reviews/comments (`REVIEW_REQUIRED`); 0 CI checks configured"
        act = "None"
    else:
        ci_note = f"CI {len(cc)}/{len(cc)} `success`" if cc else "0 CI checks"
        ev = f"0 reviews, 0 comments, {ci_note} ([PR]({p['url']}))"
        act = "None"

    lines.append(f"| [{key}]({p['url']}) | `{head}` ({mstate}) | `(f)` | {ev} | {act} |")

# Merged non-QubesOS PRs
lines.append("\n### Recently Closed Non-QubesOS Pull Requests (4 — all MERGED)\n")
lines.append("| PR | State | Class | Evidence | Action queued |")
lines.append("|---|---|---|---|---|")
for p in sorted(gh_data["closed_prs"], key=lambda x: (x["repo"].lower(), x["number"])):
    key = f"{p['repo']}#{p['number']}"
    cmts = p.get("comments", [])
    if key == "Rudd-O/qubes-shared-folders#29":
        ev = "Approved & merged by @Rudd-O 18:48Z ([comment](https://github.com/Rudd-O/qubes-shared-folders/pull/29#issuecomment-7657722483): 'Your clanker did an excellent analysis. I'm going to merge this.')"
    elif key == "Rudd-O/qubes-pass#16":
        ev = "Approved & merged by @Rudd-O 18:46Z ([comment](https://github.com/Rudd-O/qubes-pass/pull/16#issuecomment-7657703265): 'Thank you!')"
    elif key == "Rudd-O/ansible-qubes#23":
        ev = f"Merged ([PR]({p['url']})), 0 open questions"
    elif key == "fwupd/fwupd#11575":
        ev = "Approved & merged by @hughsie ([review](https://github.com/fwupd/fwupd/pull/11575#pullrequestreview-6300687328)); earlier mock-404 question answered & resolved"
    else:
        ev = f"Merged ([PR]({p['url']}))"
    lines.append(f"| [{key}]({p['url']}) | `MERGED` | `(f)` | {ev} | None |")

# Section 2: Open Issues
lines.append("\n## 2. All Open Issues Authored by `faycalbaklouti` (93 open + 16 closed)\n")
lines.append("### 2a. Open Issues With Comments (14)\n")
lines.append("| Issue | Class | Evidence | Action queued |")
lines.append("|---|---|---|---|")

ISSUE_NOTES = {
    "QubesOS/qubes-issues#11402": (
        "`(b)`",
        "@ben-grande [17:59Z](https://github.com/QubesOS/qubes-issues/issues/11402#issuecomment-7656978121) ('Diagnose and PR to the mentioned issues are welcome.') answered our 17:43Z list (#9739, #8481, #9256, #9963, #10558, #8867, #4493); PRs #1024..#1026 and diagnoses on #10558/#8867 landed 19:43-20:53Z without cross-referencing #11402",
        "`JUDGE-QUEUE/items/R3-qubes-issues-11402-backup-followup.json` (`reply`)"
    ),
    "freedomofpress/securedrop-workstation#2070": (
        "`(b)`",
        "@legoktm [11 Dec 20:45Z](https://github.com/freedomofpress/securedrop-workstation/issues/2070#issuecomment-7634283167) ('do you mind opening a PR with your proposed patch?'); PR #2071 opened 21:52Z (cross-referenced, CI 4/4 green) with no text reply on #2070 yet",
        "`JUDGE-QUEUE/items/R3-securedrop-workstation-2070-pr-link.json` (`reply`)"
    ),
    "QubesOS/qubes-issues#11406": (
        "`(f)`",
        "@marmarek closed 19:01Z mistaking `OEMDRV` for `QUBES_OEM`, reopened [19:03Z](https://github.com/QubesOS/qubes-issues/issues/11406#issuecomment-7657964567) ('Ok, we can disable OEMDRV as an extra hardening'); @ryrona2 replied to @marmarek [21:01Z](https://github.com/QubesOS/qubes-issues/issues/11406#issuecomment-7659772295); PR `QubesOS/qubes-anaconda#43` open",
        "None"
    ),
    "QubesOS/qubes-issues#11391": (
        "`(f)`",
        "@ryrona2 questions answered in [10:02Z](https://github.com/QubesOS/qubes-issues/issues/11391#issuecomment-7649599327) and [14:19Z](https://github.com/QubesOS/qubes-issues/issues/11391#issuecomment-7653161834); @marmarek & @ryrona2 metadata design exchange [18:12-18:40Z](https://github.com/QubesOS/qubes-issues/issues/11391#issuecomment-7657619624) asks us nothing; PR `qubes-builderv2#273` open",
        "None"
    ),
    "QubesOS/qubes-issues#11364": (
        "`(f)`",
        "@Atrate and @hippalectryon-0 questions answered [10 Dec 12:18Z](https://github.com/QubesOS/qubes-issues/issues/11364#issuecomment-7585697938) & [11 Dec 07:35Z](https://github.com/QubesOS/qubes-issues/issues/11364#issuecomment-7613516406); PRs `qubes-core-agent-windows#21` and `qubes-core-agent-linux#715` open",
        "None"
    ),
    "BawdyAnarchist/quBSD#13": (
        "`(f)`",
        "Our [16:28Z status/question comment](https://github.com/BawdyAnarchist/quBSD/issues/13#issuecomment-7655564174) (`JQ10`); upstream committed `d2f7fdf4` (`/compat` symlink guard), no maintainer comment yet",
        "None (awaiting maintainer)"
    ),
    "QubesOS/qubes-issues#11400": (
        "`(f)`",
        "@marmarek [13:55Z](https://github.com/QubesOS/qubes-issues/issues/11400#issuecomment-7652799944) noted hitting same bug in `qvm-create-windows-qube@ce2aa58c`; PR `qubes-core-admin#1019` open",
        "None"
    ),
    "QubesOS/qubes-issues#11331": (
        "`(f)`",
        "@HW42 split request answered [13:40Z](https://github.com/QubesOS/qubes-issues/issues/11331#issuecomment-7652595005) (split into #11399); PR `qubes-core-qrexec#256` open",
        "None"
    ),
    "QubesOS/qubes-issues#11320": (
        "`(f)`",
        "@HW42 [3 Dec 16:38Z](https://github.com/QubesOS/qubes-issues/issues/11320#issuecomment-7385183925) agreed with our nftables base-chain analysis; PR `qubes-core-agent-linux#705` open with bare-metal proof",
        "None"
    ),
    "QubesOS/qubes-issues#11350": (
        "`(f)`",
        "All comments answered through our [11 Dec 21:54Z update](https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7636121988); PRs `qubes-builder-archlinux#83` and `qubes-core-agent-linux#712` open with E2E proofs",
        "None"
    ),
    "QubesOS/qubes-issues#11365": (
        "`(f)`",
        "@unman and @marmarek settled `qvm-clone` IP-copy design [11 Dec 13:04Z](https://github.com/QubesOS/qubes-issues/issues/11365#issuecomment-7621362182); PR `qubes-core-admin#1011` fixes concurrent start conflict",
        "None"
    ),
    "mirage/qubes-mirage-firewall#238": (
        "`(f)`",
        "Only our own [11 Dec 06:59Z follow-up](https://github.com/mirage/qubes-mirage-firewall/issues/238#issuecomment-7612769020); tracked under `MV2-mirage-firewall-242`",
        "Skip (`MV2-mirage-firewall-242`)"
    ),
    "mirage/qubes-mirage-firewall#239": (
        "`(f)`",
        "Only our own [11 Dec 06:59Z follow-up](https://github.com/mirage/qubes-mirage-firewall/issues/239#issuecomment-7612769274); design question queued in `MV2-mirage-firewall-242` (`not_before 2026-12-13T15:00:00Z`)",
        "Skip (`MV2-mirage-firewall-242`)"
    ),
    "palainp/qubes-mirage-dnshole#12": (
        "`(f)`",
        "@palainp [09:55Z comment](https://github.com/palainp/qubes-mirage-dnshole/issues/12#issuecomment-7649509043) confirmed in our [13:29Z review reply on PR #13](https://github.com/palainp/qubes-mirage-dnshole/pull/13#discussion_r4898691161); tracked under `MV2-mirage-dnshole-13` (rule 7e)",
        "Skip (`MV2-mirage-dnshole-13`)"
    ),
}

for iss in sorted([i for i in gh_data["open_issues"] if i["comments"]], key=lambda x: (x["repo"].lower(), x["number"])):
    key = f"{iss['repo']}#{iss['number']}"
    cls, ev, act = ISSUE_NOTES[key]
    lines.append(f"| [{key}]({iss['url']}) | {cls} | {ev} | {act} |")

lines.append("\n### 2b. Open Issues With Zero Comments (79 — all Class `(f)`)\n")
lines.append("| Issue | Title | Class | Evidence | Action queued |")
lines.append("|---|---|---|---|---|")
for iss in sorted([i for i in gh_data["open_issues"] if not i["comments"]], key=lambda x: (x["repo"].lower(), x["number"])):
    key = f"{iss['repo']}#{iss['number']}"
    t = iss["view"]["title"].replace("|", "\\|")
    lines.append(f"| [{key}]({iss['url']}) | {t} | `(f)` | 0 comments ([issue]({iss['url']})) | None |")

lines.append("\n### 2c. Recently Closed Issues Authored by `faycalbaklouti` (16) and Commented Open Issues (13)\n")
lines.append("- **16 closed issues checked (`github-raw.json` `closed_issues`):** 0 unanswered questions. Previously closed/redirected tickets (`QubesOS/qubes-issues#11323` not applicable, `#11367` policy-intended design, `#11361` upstreaming batch hypercalls, `#11326/#11327/#11329` upstreamed to mailing lists) were already accepted without argument (`(e)` historical, nothing pending); `#11310/#11315/#11316/#11317/#11322/#11324/#11328/#11357/#11360` and `Rudd-O/ansible-qubes#22` are resolved/merged (`(f)`).")
lines.append("- **13 open issues authored by others where we commented (`github-raw.json` `commented_open_issues` + `#11202`):** `#8867`, `#10558`, `#8481`, `#9256`, `#8618`, `#9963`, `#11352`, `#9739`, `#1962`, `#9717`, `#11121`, `#10443`, `#11202` (closed) — our comment is still the latest comment on every one (`(f)`).\n")

# Section 3: Mailed Patches
lines.append("## 3. Public Mailing-List Threads (`sent-ids.txt`, `ACTIONS.md`, `mail-ledger.json`)\n")
lines.append("- `https://lore.kernel.org/all/<message-id>/` HTTP probe (`probe_archives.py`): returned HTTP 200 Anubis JS bot challenge (`Making sure you're not a bot!`), recorded after one attempt per brief. Full `lore.kernel.org` coverage was obtained cleanly via its official NNTP server `nntp.lore.kernel.org:119` (`49/51` Message-IDs present; `XOVER` + `ARTICLE` across `linux-usb`, `linux-block`, `netdev`, `xen-devel`, `grub-devel`, and `linux-kernel`).")
lines.append("- `lists.xenproject.org/archives/html/xen-devel/2026-12/` (`930` messages) and `win-pv-devel/2026-12/` (`76` messages), `lists.gnu.org/archive/html/grub-devel/2026-12/`, `lore.freedesktop.org/grub-devel/`, `lists.dyne.org` (`dng`), `lists.alpinelinux.org` (`~alpine/devel`), Codeberg (`tasket/wyng-backup#311`, `waterfish/*`), and Forgejo (`ayakael.net/forge/{qports,qubes-builder-alpine}`) all returned HTTP 200.\n")

lines.append("| Thread / Series | List / Target | Class | Archive & Reply Evidence | Action queued |")
lines.append("|---|---|---|---|---|")
MAIL_ROWS = [
    ("`usbip` bounds/ISO/flags v2 (`0/4..4/4`, `<179705376184.2692759.3157093445238577862@proton.me>`)", "`linux-usb`", "`(e)`",
     "**Greg Kroah-Hartman** rejected anonymous unsigned patches at 16:07Z: `<2026121254-aversion-itinerary-3170@gregkh>` (NNTP `#139561` on 4/4: 'Sorry, but no, this is not how kernel development works at all.') and `<2026121222-prism-refining-4f02@gregkh>` (NNTP `#139562` on 0/4: 'Nope, not allowed at all for obvious reasons.'); `sashiko-bot` `#139538..139541` flagged missing DCO + `usbfs` 128-pkt commit-msg example",
     "None (never argue per rule 4/7a; recorded in `usbip-review-notes.md` & surfaced to user)"),
    ("`usbip` stub_rx/vhci UAF & cleanup (`0/4..4/4`, `<179707125195.2941208.7396187423049414477@proton.me>`)", "`linux-usb`", "`(f)` / `(e)`",
     "Archived on lore NNTP `#139584..139588`; 0 human replies; `sashiko-bot` `#139589..139592` (18:48-18:53Z) flagged missing DCO + verified technical findings on 1/4 (`GFP_ATOMIC`), 3/4 (`err_urb` `URB_FREE_BUFFER` SG `kfree`), 4/4 (`URB_DMA_MAP_SG` + IRQ-disabled giveback)",
     "None on list (Greg KH rejected unsigned `usbip` patches at 16:07Z); kernel-verified errata saved in `usbip-review-notes.md`"),
    ("`usbip` bounds/ISO/flags v1 (`0/4..4/4`, `<179702178325.2144882.12541772547559263173@proton.me>`)", "`linux-usb`", "`(f)`",
     "Superseded by v2; only `sashiko-bot` `#139427..139430` (already fixed in v2)", "None"),
    ("`xencrsh` blkif & VPD (`0/2..2/2`, `<179702190446.2145440.3171886955490879524@proton.me>` + v2 1/2)", "`win-pv-devel`", "`(f)`",
     "Tu Dinh [msg00075.html](https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00075.html) (11 Dec 20:53Z) answered 12 Dec 07:05Z (`<179705914649.2751945.9377829837413061700@proton.me>`, in non-subscriber list moderation); 0 newer messages (`msg00075` is latest)",
     "None (already answered)"),
    ("`xenvif` GSO RX validation (`<179711007295.3734553.2199098032049235609@proton.me>`, sent 21:15Z)", "`win-pv-devel`", "`(f)`",
     "Sent 21:15Z, held in `win-pv-devel` non-subscriber moderation; 0 replies (note: Tu Dinh has related `[PATCH v2 08/26]` in `msg00056.html`)", "None"),
    ("`xen-blkback` halted ring / idle wakeups (`0/2..2/2`, `<179697602708.1478284.7239849330416841768@proton.me>`)", "`xen-devel`, `linux-block`", "`(e)`",
     "Roger Pau Monne [msg00788.html](https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00788.html) & [msg00800.html](https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00800.html) (11 Dec, declined taking unsigned patch under his name) already answered 11 Dec; 0 new replies",
     "None (closed)"),
    ("`xen-netback` xdp-headroom & Toeplitz (`1/2..2/2`, `<179702565712.2219494.5777281738138446436@proton.me>`)", "`xen-devel`, `netdev`", "`(f)`",
     "`netdev-bot+sinfo` (`msg00917.html` / NNTP `#1320285`) already answered 12 Dec 06:06Z (`msg00887.html` / NNTP `#1320286`); 0 human replies", "None"),
    ("`tools/libs/vchan` init cleanup (`<179697601127.1478221.11641778781224378619@proton.me>`)", "`xen-devel`", "`(f)`",
     "Archived at [msg00784.html](https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00784.html); 0 replies", "None"),
    ("`xen/evtchn` BIND_STATIC & STATUS (`0/2..2/2`, `<179702185684.2145175.6463388890604751600@proton.me>`)", "`xen-devel`", "`(f)`",
     "Archived at `msg00838..00840.html`; 0 replies", "None"),
    ("`tools/xenconsoled` log cap (`<179702206591.2146451.14048442832911466255@proton.me>`)", "`xen-devel`", "`(f)`",
     "Archived at `msg00841.html`; 0 replies", "None"),
    ("`x86/ioreq`, `x86/hvm` (superseded by XSA-549), `x86/passthrough pt_irq` (`msg00877..00879.html`)", "`xen-devel`", "`(f)`",
     "Archived at `msg00877..00879.html` (08:18Z XSA-549 withdrawal reply `<179706351617...>` in moderation); 0 external replies", "None"),
    ("`tools/xenstored` 5 single RFCs (`ta-mem`, `watch-stall`, `stale-perms`, `domid-any`, `xsa514-pad`)", "`xen-devel`", "`(f)`",
     "Archived at `msg00880..00884.html` (+ `security@` Cc replies `msg00911..00912.html`); 0 external replies", "None"),
    ("`tools/xenstored` `XS_RELEASE` stubdom (`0/2..2/2` `msg00908..00910` + E2E follow-up `msg00919`)", "`xen-devel`", "`(f)`",
     "Archived at `msg00908..00910.html` & `msg00919.html`; 0 external replies", "None"),
    ("`xen/gntalloc` (`<179709123459.3605882.12490489379420868693@proton.me>`) & `x86/xen` discontig (`<179709124982.3606079.13368049057778547303@proton.me>`)", "`xen-devel`, `LKML`", "`(f)`",
     "Archived at `msg00902..00903.html` (NNTP `#707166..707167`); 0 replies", "None"),
    ("`xen-blkfront` (`0/2..2/2` `msg00904..00906`) & `xen-blkback` ring active (`msg00907`)", "`xen-devel`, `linux-block`", "`(f)`",
     "Archived at `msg00904..00907.html` (NNTP `linux-block` `#152657..152660`); 0 replies", "None"),
    ("`xen/privcmd` `mremap` (`<179710951130.3730541.16511326580612760178@proton.me>`) & `mmap_resource` (`<179710958040.3731173.1329525945302665159@proton.me>`)", "`xen-devel`, `LKML`", "`(f)`",
     "Archived at `msg00921..00922.html` (NNTP `#707185..707186`); 0 replies", "None"),
    ("`x86/viridian` `start_stimer` (`<179710976338.3732406.5946460840315570186@proton.me>`)", "`xen-devel`", "`(f)`",
     "Archived at `msg00923.html`; 0 replies", "None"),
    ("`xen-netback` ctrl ring (`<179710989817.3733247.18008165618947494723@proton.me>`) & `xen-netfront` RX (`<179710996930.3733725.12311529091625463099@proton.me>`)", "`xen-devel`, `netdev`", "`(f)`",
     "Archived at `msg00924..00925.html` (NNTP `netdev` `#1320543..1320544`); 0 replies", "None"),
    ("`VT-d` fault regs & RMRR (`0/2` `<179711021235.3735659.5086459426218107048@proton.me>`, `1/2` `<179711021235.3735659.13639715847617383918@proton.me>`)", "`xen-devel`", "`(f)`",
     "Archived at `msg00926..00927.html` (0 replies; 2/2 held by Proton 554 limit, tracked in `JUDGE-QUEUE/held/XKe2e2-xen-xen-vtd-fault-regs-rmrr.md`)", "None (mail drain scheduled)"),
    ("GRUB Multiboot ELF & Xen cmdline (`<179704986062...>` on `gnu.org`; `<179706402945...>` + E2E `<179707812793...>` on `freedesktop.org`)", "`grub-devel`", "`(f)`",
     "GNU copy archived at [2026-12/msg00015.html](https://lists.gnu.org/archive/html/grub-devel/2026-12/msg00015.html) (0 follow-ups); freedesktop copies still in list moderation (`lore.freedesktop.org/grub-devel/new.atom`); 0 replies", "None"),
    ("Devuan 6 `allinone` (`<179706232691...>` + E2E v2 `<179707757559...>`)", "Direct (`waterfish`) / Devuan", "`(f)`",
     "Direct maintainer mail; 0 public posts on `lists.dyne.org` (`dng`) or `codeberg.org/waterfish/*` (last repo push June 2026)", "None"),
    ("Alpine `qports` & `qubes-builder-alpine` (`<179706235706...>` + E2E v2 `<179707759743...>`)", "Direct (`ayakael`) / Alpine", "`(f)`",
     "Direct maintainer mail; 0 public posts on `lists.alpinelinux.org/~alpine/devel` or `ayakael.net/forge/{qports,qubes-builder-alpine}`", "None"),
    ("Wyng backup (`codeberg.org/tasket/wyng-backup/issues/311`)", "Direct (`tasket`) / Codeberg", "`(f)`",
     "@tasket opened [issue #311](https://codeberg.org/tasket/wyng-backup/issues/311) and committed `736a4b1654` on `fix08` requiring explicit `--encrypt=off`; 0 questions", "None"),
]
for thr, lst, cls, ev, act in MAIL_ROWS:
    lines.append(f"| {thr} | {lst} | {cls} | {ev} | {act} |")

open(f"{BASE}/sweep.md", "w").write("\n".join(lines) + "\n")

# 6. Write triage.json
triage = {
    "lane": "R3",
    "completed_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
    "model": "gemini-4-carbon (0 policy refusals, 0 fallbacks)",
    "counts": {
        "open_non_qubesos_prs": {
            "total_in_scope": 30,
            "skipped_unrelated": 7,
            "skipped_mv2_queued": 4,
            "class_a_change_requested": 0,
            "class_b_unanswered_question": 0,
            "class_c_ci_failure": 0,
            "class_d_merge_conflict": 0,
            "class_e_rejected_or_closed": 0,
            "class_f_nothing_pending": 30
        },
        "closed_non_qubesos_prs_recent": {
            "total": 4,
            "merged": 4,
            "class_e_rejected": 0,
            "class_f_nothing_pending": 4
        },
        "open_issues_authored": {
            "total": 93,
            "with_comments": 14,
            "zero_comments": 79,
            "class_a_change_requested": 0,
            "class_b_unanswered_question_or_pr_request": 2,
            "class_c_ci_failure": 0,
            "class_d_merge_conflict": 0,
            "class_e_rejected_or_closed": 0,
            "class_f_nothing_pending": 91
        },
        "mail_threads": {
            "total_series_checked": len(MAIL_ROWS),
            "lore_http_status": "HTTP 200 Anubis bot challenge on single test fetch https://lore.kernel.org/all/179702178325.2144882.12541772547559263173@proton.me/; bypassed cleanly via official NNTP nntp.lore.kernel.org:119 (49/51 Message-IDs archived)",
            "class_a_change_requested": 0,
            "class_b_unanswered_question": 0,
            "class_e_rejected_or_declined": 2,
            "class_f_nothing_pending": len(MAIL_ROWS) - 2
        }
    },
    "queued_manifests": [
        f"{JQ_ITEMS}/R3-qubes-issues-11402-backup-followup.json",
        f"{JQ_ITEMS}/R3-securedrop-workstation-2070-pr-link.json"
    ],
    "needs_user_or_orchestrator": [
        "Greg Kroah-Hartman rejected anonymous unsigned Linux usbip v2 patches on linux-usb (2026-12-12 16:07Z, <2026121254-aversion-itinerary-3170@gregkh> and <2026121222-prism-refining-4f02@gregkh>) for lacking a real-name DCO Signed-off-by. Per REVIEW-RULES.md (e) and AGENTS.md rule 7a, no reply was queued and no unsigned patches should be resent to linux-usb.",
        "sashiko-bot@kernel.org automated reviews on usbip stub-rx-vhci (18:48-18:53Z) identified genuine standalone patch bugs in 3/4 (err_urb URB_FREE_BUFFER kfree on SG pages) and 4/4 (URB_DMA_MAP_SG not cleared on priv_rx SG giveback + IRQs enabled across usb_hcd_giveback_urb), verified against kernel source in /srv/qubes-lab/runs/completion-20261212/R3/usbip-review-notes.md for tracker patch errata."
    ],
    "lab_vms_created": []
}
open(f"{BASE}/triage.json", "w").write(json.dumps(triage, indent=2) + "\n")
print("Wrote sweep.md, usbip-review-notes.md, triage.json, 2 drafts, and 2 JUDGE-QUEUE manifests.")

