# LHF-SWEEP-SH-RUST-20261217-ver: verification of the shell and Rust sweep leads

None of the 9 leads is a security issue a Qubes user can be hit by, so nothing is queued for the judge. Two are real bugs worth a tracker note (lead 1, a quoting bug in a udev script; lead 4, a past-the-end write in unshipped Rust code). The rest are dependency pins with no attacker who gains anything, or code that no Qubes release ships.

| Finding | Verdict | Evidence tier | Proposed kind:priority | Where it should go | Proof |
|---|---|---|---|---|---|
| 1. qubes-linux-utils `udev-block-add-change` `refresh_another()` unquoted `$launch_env` | downgraded: quoting bug is real; device-controlled TAB/newline refuted | live udev on aws2 (systemd 255, not a Qubes template) + model of the function + systemd v255/v257/main source | `bug:low` | tracker only | `verdicts/lead1-qubes-linux-utils-udev-refresh-another.md`, `raw/lead1-udev/lead1-tab-props-test.log` |
| 2. securedrop-client `Cargo.lock` url, h2, tokio | refuted: sd-app only crashes the proxy run that serves its own request | source read | none (hygiene) | tracker only | `verdicts/leads2-9.md#lead-2`, `raw/lead2-6-securedrop-source.log` |
| 3. stubdom-linux libusb 1.0.23, busybox 1.38.0 | downgraded: old libusb is real; worst case stops one HVM's own device model; busybox applets not run on guest data | source and manifest read | `bug:low` | tracker only | `verdicts/leads2-9.md#lead-3`, `raw/lead3-stubdom-extra.log` |
| 4. rust-vmm-xen `retry_paged_pages()` index past end | downgraded: real 4-byte zeroing past `err`, then `EINVAL`; unshipped, trigger needs Xen paging | source read + hand trace, not run | `bug:low` | tracker only | `verdicts/leads2-9.md#lead-4`, `raw/lead4-5-shipping-and-privcmd.log` |
| 5. qubes-vhost-frontend `xfm.rs` `mut_from_ref`, vCPU index | refuted: lint in unshipped WIP; vCPU count set by dom0 and within one page | source read | none | tracker only | `verdicts/leads2-9.md#lead-5`, `raw/lead5-vhost-frontend-source.log` |
| 6. securedrop-client app zod 4.3.5 | refuted: only the server, which can already deny service, controls the input | source read | none (hygiene) | tracker only | `verdicts/leads2-9.md#lead-6`, `raw/lead2-6-securedrop-source.log` |
| 7. notification-proxy Arch lockfile, nixos-qubes lockfile | refuted: those lockfiles build only the guest-side client; dom0 server uses Fedora crates | packaging read | none | tracker only | `verdicts/leads2-9.md#lead-7`, `raw/lead3-7-extra.log` |
| 8. qubes-system76-firmware `Cargo.lock` | refuted: not built or shipped by any Qubes config; last commit 2024-01 | source and packaging read | none | tracker only | `verdicts/leads2-9.md#lead-8`, `raw/lead8-system76-source.log` |
| 9. maqp/tfc pinned cryptography, urllib3, certifi, idna | downgraded: pins are old; no reach to X448 or the relay shown | manifest read | none (hygiene) | tracker only | `verdicts/leads2-9.md#lead-9`, `raw/lead9-tfc-source.log` |

Judge-queue items: none. No lead met the claim bar, and non-security findings get tracker notes only. The note texts are in `tracker-notes.md`.

Duplicates: none of our submissions or open PRs covers these leads (`raw/dup-check.log`, `raw/lead1-udev/02-dup-search.log`).

## What was and wasn't tested

The only live run is lead 1's udev behaviour, on aws2's Ubuntu systemd 255 with a loop device carrying an untrusted GPT table and ext4 label. It was not repeated on a Qubes 4.3 template (systemd 257); for that version the verdict rests on the v257 source, which uses the same sanitizing calls. No USB device was emulated, so the USB and SCSI string paths rest on the `usb_id`/`scsi_id` source. Leads 2-9 rest on source, manifest and packaging reads at the commits named in each log. Nothing was built or run for them, and the dependency advisories were not checked one by one against their upstream changelogs.

## Lab resources

No VM or lab qube was started. The lead 1 test made one loop device and image on aws2 and removed both; the log ends with `cleanup: loop devices still on our image: 0`.

## Models

The finder lane's leads were written by Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`). This lane's earlier attempts ran on Claude Opus 5.5 and Claude Fable 5.1. OpenAI GPT 6.3 Astra (refusal fallback, thinking max) did not produce the verdicts, the live lead 1 test, the other evidence logs or this summary: its 10 records in the main verification transcript (`out.jsonl`) all errored and none completed. That transcript's 96 completed assistant tool-use responses are Claude's (Opus 5.5 66, Fable 5.1 30); reflection transcripts are not verification and are not counted.
