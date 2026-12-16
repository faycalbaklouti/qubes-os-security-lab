# Council FINDINGS-EXP-U37-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: ai-gateway/gemini/gemini-4-neon | 12 cuts applied, 0 not found | - | - | 391 s |
| reader docs-prose.patch: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 180 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U37-A2/round-3/cut-docs-prose.patch` (12 cuts applied, 0 not found in the text).

### Cuts

- DELETE "Other interfaces on the same device don't stop it."
- DELETE "It has no network."
- DELETE ", and raised from `bug:low` by the verifier"
- DELETE "; the verifier found the hang"
- DELETE "- The first run missed the existing upstream source-key issue."
- DELETE "It stays here because non-security bugs found by code reading go to this tracker first."
- DELETE "The [advisory][adv] has the state."
- DELETE "A qube outside SecureDrop could start an `sd-viewer` disposable and write from it to `sd-log`. `sd-gpg` could write to `sd-log`. Salt copied the Journalist Interface's client-auth key into management disposables. The updater crashed on malformed progress values. A source that a sync deleted could come back with a new key."
- DELETE "So qubes without their own setting get such a disposable when they ask for `@dispvm`."
- DELETE ", and the finder rated the finding a non-security bug"
- DELETE "The verifier's runs above replace that verdict."
- DELETE "The template here was built by hand with the same steps."

### Reader

1. This diff adds four documentation pages recording an audit of SecureDrop Workstation on Qubes OS 4.3.2 from 14 December 2026: one medium-severity security advisory, one set of audit notes, and two proof READMEs. The main finding is that SecureDrop's dom0 USB attach service automatically attaches any USB device advertising a storage interface as a whole device to `sd-devices`, letting a keyboard function on the same device log in on `tty1` as passwordless `user` and run passwordless `sudo` for root. The remaining pages document five non-security findings, a related Qubes `getty@tty1` drop-in bug, clean isolation checks, verifier corrections, and test limitations.

2. For SecureDrop Workstation users on Qubes OS, anyone who plugs an attacker-controlled composite USB device into the workstation—or compromises `sys-usb`—can get root inside `sd-devices`, the networkless named disposable that handles all exported files and export drives, until it restarts. That happens because `securedrop-usb-attach.service` passes the whole device to `sd-devices` whenever any interface is USB storage (and similarly to `sd-printers` for printer interfaces), while `sd-devices` has an active login prompt on `tty1`, a blank password (`NP`) on `user` after `qubes-core-agent` upgrades, and passwordless `sudo`. For the five secondary non-security findings in SecureDrop Workstation and Qubes OS: any non-SecureDrop qube can launch an `sd-viewer` disposable via `@dispvm` and write to `sd-log`; Salt copies the Journalist Interface onion address and client-auth key into every management disposable during staging; dom0 policy lets `sd-gpg` write to `sd-log`; `sdw-updater` crashes on `inf`, `nan`, unknown-qube progress lines, or non-UTF-8 network-check output and can hang after `inf` with large subsequent output; a deleted source in `securedrop-client` can be re-added with a new key (already open upstream as `securedrop-client#3776`); and Qubes's `qubes-core-agent` getty drop-in targets `getty@tty.service` instead of `getty@tty1.service`. For existing pages in this repository today: not stated.

3. The diff adds four new Markdown files to the repository—an advisory (`advisories/04-community-projects/10-MEDIUM-securedrop-workstation-usb-keyboard-root-in-sd-devices.md`), an audit summary (`docs/audits/exp-u37-2026-12-14.md`), and two proof READMEs (`proofs/freedomofpress__securedrop-workstation__installed-checks-2026-12-14/README.md` and `proofs/freedomofpress__securedrop-workstation__usb-attach-composite-keyboard/README.md`). No code patches, raw logs, scripts, or repository index updates are included in this diff.

4. Partially stated. The text explains why only the USB issue receives a security advisory (the other five findings have no demonstrated security impact, one is already tracked upstream, and the non-security items plus the Qubes `tty1` bug came from code reading and tests rather than user reports so they stay in this tracker). It also explains why verifier conclusions override the first run (in the first run `sd-devices` timed out starting) and why findings 01 to 03 rely on first-run logs plus verifier notes (the verifier's logs for those three were lost before publication). Why a public advisory is being merged before reporting privately to `security@freedom.press`, why the gadget and typing scripts are left unpublished, why internal IDs remain in public filenames while another internal name was stripped, and why no root index file is updated are not stated.

5. Before merging, I would check or ask about these points:
   - Reconcile the contradiction around `sd-devices` policy reach using `07-attacker-sd-devices.log`: the advisory says policy lets `sd-devices` write to `sd-log` and open files in new `sd-viewer` disposables, whereas both the audit notes and the installed-checks proof README summarize the exact same test log as allowing only `securedrop.Log` to `sd-log` and stock dom0 services.
   - Fix the folder links in the `Files` table of `proofs/freedomofpress__securedrop-workstation__installed-checks-2026-12-14/README.md`: the links labeled as directory paths (`logs/`, `scripts/`, `test-changes/`) currently point to single files (`logs/00-versions.log`, `scripts/f05_check.py`, `test-changes/01-dispvm-tag-policy-denies.patch`) instead of those directories.
   - Confirm that every linked artifact exists on the target branch and that no links are broken: this diff links to logs, scripts, and test-change patches in both proof folders, to `docs/audits/exp-u58-2026-12-15.md`, and to two section anchors in `proofs/freedomofpress__securedrop-workstation__live-checks-2026-12-15/README.md`. I would also check that advisory number `10` does not collide in `advisories/04-community-projects/` and ask whether root `README.md` should be updated to list the new medium-severity advisory.
   - Clarify upstream disclosure status: both the advisory and audit notes state that SecureDrop's `SECURITY.md` requests private reports to `security@freedom.press` and that no report had been sent by 16 December 2026. I would confirm whether a private notice has been sent or is intentionally deferred/skipped before making this public.
   - Ask why the `dummy_hcd` device-emulation and typing scripts for the USB finding are unpublished when scripts for the non-security checks are published, since omitting them makes reproducing the headline security finding harder.
   - Verify the advisory's `Am I affected?` commands and completeness: the text admits the two commands were never run in that form, and they do not check the third prerequisite listed earlier (passwordless `sudo`), even though the advisory claims root.
   - Fix the unnumbered finding references in `docs/audits/exp-u37-2026-12-14.md`: later sections repeatedly cite findings 01 through 06 by number, but the `Findings` table has no numbers and puts finding 04 first, so a reader cannot tell which row corresponds to which number without inspecting link targets.
   - Audit the USB proof logs for accidental lab leaks: the installed-checks proof README documents redacting five unrelated qube names, a policy filename, host name, boot ID, and build paths, whereas the USB proof README says its logs are unchanged from the runs. I would verify those raw logs do not leak lab identifiers, and confirm whether keeping internal names (`exp-u37`, `exp-u58`, `matrix-u37.json`) in public paths matches repository convention.
   - Check smaller content and formatting issues: verify that `securedrop-workstation-config`'s setup script after `paxctld` truly touches only desktop and MIME files; state in the advisory itself that `sd-printers` was not tested (it is mentioned twice in the advisory, with the untested caveat only in the proof README); address or note in `Workaround` that trusting plugged-in drives does not mitigate the compromised-`sys-usb` threat mentioned in the opening paragraph; remove untested speculation about a locked screen in `Workaround`; link the short commit hash `979de2f5` consistently; clean up stray double spaces across three files, the stray blank line splitting the bullet list in `docs/audits/exp-u37-2026-12-14.md`, and internal workflow jargon (`kind review`, `text review and cuts`) in the `Models used:` footers.

6. From `advisories/04-community-projects/10-MEDIUM-securedrop-workstation-usb-keyboard-root-in-sd-devices.md`:
   - `That qube is `sd-devices`.`
   - `SecureDrop Workstation is the Freedom of the Press Foundation's project for Qubes OS.`
   - `This isn't a Qubes Security Bulletin.`
   - `The rating is this tracker's.`
   - `The service runs in the dom0 user session, so a locked screen probably doesn't stop it.`
   - `That wasn't tested.`
   - `The [proof page][proof] covers the setup, every run, test changes and limitations.`
   - `The [audit notes][notes] cover the other findings.`
   - `Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification and login runs by Claude Opus 5.5, kind review by Gemini 4 Neon, repeat on the full install by Gemini 4 Neon, this page by Claude Opus 5.5, text review and cuts by GPT 6.3 Astra.`

   From `docs/audits/exp-u37-2026-12-14.md`:
   - `It has its own [advisory][adv].`
   - `A verifier checked every finding, partly in its own lab.`
   - `Its results take precedence here.`
   - `No result depends on timing or memory.`
   - `Our earlier reports to this project, [securedrop-workstation#2070][2070] and [#2071][2071], are about export paths with spaces in another tool.`
   - `Models used: finding and first run by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5, kind review of the USB finding by Gemini 4 Neon, re-runs of two checks and this page by Claude Opus 5.5, text review and cuts by GPT 6.3 Astra.`

   From `proofs/freedomofpress__securedrop-workstation__installed-checks-2026-12-14/README.md`:
   - `Both commits were the heads of `main` on 14 December 2026.`
   - `No result here depends on timing or memory.`
   - `Names containing `u37` or `U37` retain the audit's internal name.`
   - `Models used: finding, live runs and test changes by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification and the two check scripts by Claude Opus 5.5, re-runs and this page by Claude Opus 5.5, text review and cuts by GPT 6.3 Astra.`

   From `proofs/freedomofpress__securedrop-workstation__usb-attach-composite-keyboard/README.md`:
   - `That qube is `sd-devices`.`
   - `The [advisory][adv] has the impact, a check for your own system and the fix state.`
   - `No result depends on memory.`
   - `Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification, login runs and offline checks by Claude Opus 5.5, kind review by Gemini 4 Neon, repeat on the full install by Gemini 4 Neon, this page by Claude Opus 5.5, text review and cuts by GPT 6.3 Astra.`

7. No, because there is no "Testing and verification" collapsed section in this text—it is a diff of four Markdown documentation files with no collapsed blocks, and the test setups, log citations, and caveats are already inline across the pages. If the pull request carrying these files did include a collapsed "Testing and verification" section, I would open it to see whether broken links, log redactions, and the `Am I affected?` commands were checked before merging, since the pages themselves leave those checks unconfirmed.
