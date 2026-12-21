# PLAN: proof page for the Xen PAE PDPT read (X44-0020-01 + V-002-01)

## Problem

The Xen security report and a Qubes OS issue will both link one public proof page for this finding. The page must say in plain words what breaks and who can trigger it, which Xen versions and Qubes OS releases have the code, what the test ran on and what it showed, with the decisive log lines byte for byte and the full logs linked, and the model of every step. No exploit steps, no reproduction code, no reporting status.

## Options

A. README only. Quote the decisive lines from the lab record `work/XL-003/LAB.md` at a fixed commit and link that record as the logs.
   - Pro: one file, nothing new to scrub.
   - Con: LAB.md is a working record, not a log. The PAE run logs are not in the tracker at any commit: `.gitignore` drops `*.log` outside `proofs/`, and the work mirror skips `.console` files. So "link the full logs" can't be met.

B. README plus the four PAE run logs in `logs/` of the new folder (one run per boot, plus the trial run on boot 1). Scrub only our internal run name and finding numbers out of the published copies (domain name, file paths, the title line), say so on the page, and quote the fold from the published run 1 log. Link the lab record once, at a fixed commit, for the setup facts that only it holds (the Xen banner `debug=n`, KSM on the KVM host, the CPU).
   - Pro: the excerpt can be checked against a published file; the folder looks like the other `xenproject__xen__*` proof folders (README plus `logs/`).
   - Con: five lines per log differ from the lab originals (documented); the logs are not "mirrored" files as the brief assumed.

C. README plus every XL-003 log (serial, boot, host transcripts).
   - Con: publishes SSH host-key fingerprints, a LUKS UUID, the lab host name and the other finding's runs; more scrubbing, more noise for a reader.

## Choice: B

Evidence for the readers' preference: the newest Xen proof page in the tracker (`proofs/xenproject__xen__pt-irq-device-intx-bounds/README.md`, 21 Dec, written by Claude Opus 5.5, reviewed by GPT 6.3 Astra) has the layout the brief asks to follow: H1 with the symptom, a two-paragraph lead (what breaks, who, what was not shown, fix status), Results with a small table and one fold, Test setup table, Why it happens, status table, Not tested, Steps and models. Most `xenproject__xen__*` folders ship their logs next to the README (`gnttab-cache-flush-page-overrun/logs/`, `msi-enable-breaks-msix-for-next-owner/logs/`). The user's 15 Dec rule: decisive lines only, full logs on the proof page. `msix-bare-metal-amd-vi/README.md` shows how a page states names replaced in its logs.

## What goes where

- Visible: symptom and who (lead); the five-arm result table; setup table; cause; version table with "no fix yet"; not tested; steps and models table; disclosure sentence.
- One fold: run 1 log lines 1-2 (version, boot, KSM) and 22-34 (test console).
- Linked: `logs/` (four runs), the lab record at commit 5b54687a3.
- Left out: reporting status, priority tag, routing, test design numbers beyond the console lines, the test program and scripts, internal IDs and lane names.
