# B3: whole-tree public scan of the tracker

The whole tree at origin/main `4da284f` (17 Dec 2026) has 67 real findings. 66 are copies of the lab host's internal EC2 host name in `work/`. The other is one line that names two people we notified by private mail. Our own public addresses appear 0 times. There are no tokens, keys, cloud instance or account IDs, or cost figures. `ops/` and `skills/` have 0 findings.

The fixes are in the orchestrator's hands: lanes can't push. The `ops_sync.py` change below scrubs the host name, and the next `work_sync.py` run rewrites the 66 files. The private-mail line needs a one-line edit or a decision.

## What the old scan reported

On the same tree the old scanner reports 10,023 hits: 5986 mail addresses, 4008 IPv4 and 29 IPv6 (the 9965 in the brief came from an earlier commit). The new scanner sorts each of these hits into a kind by a rule on its shape and its line. It never uses a list of known values. Each group below has three example locations (file:line on origin/main).

| Group | Hits | Examples |
|---|---:|---|
| Our own infrastructure (addresses) | 0 | none |
| Third-party public services in traces: DNS servers, Tor relays and exits, names resolved by `wget` or `host`, remote ends of web connections, mail relays | 1667 | `proofs/QubesOS__qubes-core-agent-linux__711-dns-conntrack/logs/live/dns-stock.log:45`, `proofs/Kicksecure__tor-control-panel__7/logs/regression-gui-and-obfs4.log:49`, `proofs/QubesOS__qubes-doc__security-pages-4.3.2/05-firewall-settings-note/logs/f05-first-run.log:25` |
| Example, test and documentation addresses: repeated or counting digits, `/1` blocks, test fixtures, private addresses a bug under test turned public, reserved mail domains | 1027 | `advisories/02-outside-threat-model-worth-fixing/57-MEDIUM-mirage-firewall-split-git-qubes-tunnel-and-contrib-packages.md:64`, `advisories/WORKAROUNDS.md:1624`, `reproducers/H12-01-to-04-firewall-nftables/test_firewall_bugs.py:63` |
| Version strings that look like addresses (package versions with four parts) | 1526 | `advisories/02-outside-threat-model-worth-fixing/67-MEDIUM-OPTIN-xenvbd-live-sector-size-change-leaks-windows-qube-memory.md:5`, `audit/tcb/dom0-bom-remaining-tcb.md:42`, `docs/audits/exp-u66-2026-12-15.md:83` |
| Other people's addresses quoted from public patches, signing keys, copyright lines and list mail, plus list and role addresses | 3852 | `patches/qubes-vmm-xen-r4.3.patch:39`, `patches/verified/ecosystem-xenstored-20261211/21-qubes-builder-rpm-google-chrome-https-repogpg.diff:126`, `docs/audit-completion-and-submission-manifest-2026-12-11.md:291` |
| Our own public Message-IDs (list mail sent from our public contact address) and compiler build banners in boot logs | 223 | `README.md:661`, `advisories/01-in-qubes-threat-model-qsb/README.md:13`, `advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md:12` |
| Text that only looks like a mail address: systemd units, `GLIBC_2.2.5` symbols, `pytest.mark`, ASan frames, SSH protocol names | 1727 | `advisories/04-community-projects/10-MEDIUM-securedrop-workstation-usb-keyboard-root-in-sd-devices.md:79`, `docs/audits/exp-u37-2026-12-14.md:112`, `patches/qubes-anaconda-addon.patch:229` |
| Real findings | 1 | `verification/maintainer-triage/upstream-status-2026-12-10.md:63` |

The old scanner already accepted our own public contact address (the Proton address and the GitHub noreply address), so those don't appear among its hits. The new scanner counts them as their own kind: 4609 matches on the whole tree.

## Final whole-tree result

The new scanner, run as `public_scan.py --path . --own <file> --examples 3` on the lab host, gives this result:

```
scanned 104904 text files under . at origin/main: 67 hits
own addresses checked: 7 from 1 file(s)
findings:
  cloud-internal-hostname 66
  email 1
```

With `--path ops/` and `--path skills/` it reports 0 hits each. The `own-address` check used the 7 public addresses in the lane host's ssh config, which is all of our addresses this lane can read. The other 7 of our 14 addresses are only on the workstation. The orchestrator checked all 14 by exact value before this lane and found 0, and the `ops_sync.py` change below passes all 14 to every push gate run.

| Finding | Count | Where | What to do |
|---|---:|---|---|
| `cloud-internal-hostname` | 66 | 64 files in 10 lane folders under `work/` (51 of them in one folder) | The lab host's EC2 name, written bare without its `.ec2.internal` domain. The scrubber only matched the name with the domain. The fix is in `ops_sync.py` `SCRUB_IDS`. All 10 source lane folders still exist, so the next `work_sync.py` run rewrites the files. |
| `email` | 1 | `verification/maintainer-triage/upstream-status-2026-12-10.md:63` | Names two maintainers and their addresses as recipients of our private encrypted notifications. The addresses themselves are public, but `ops_sync.py` drops entries like this from the memory. Reword the line to "notified by mail" without names and addresses, or keep it on purpose. |

This lane scrubbed nothing, because the tracker checkout is read-only for lanes. Git history keeps what was published before, and this pass does not rewrite it.

## People files

I read all 12 folders under `ops/memory/people/` (11 maintainers, contributors and forum members, and `human/` for the user), `ops/memory/system/human.md` and `ops/memory/README.md`. The copies under `work/ops-stage/ops/memory/` are byte-identical (checked blob by blob).

Every observation about another person names a public source. The sources are GitHub reviews and comments, the public status room, the Qubes forum thread 44428 and xen-devel, where the scrubber already replaced Stefano Stabellini's address and Message-ID with `<email>`. None quotes private mail, a private channel, cost figures or account data.

Two entries about the user need the orchestrator's decision:

| Entry | Why | Suggestion |
|---|---|---|
| `people/human/observations.md` [2026-12-15]: the user's GitHub access is token-only and desktop clients can't post comments | Account detail; its source is marked as the agent's paraphrase with no public message behind it | Drop it from the published copy, or keep only the decision it led to (texts for Marta's repositories are held for the user) |
| `system/human.md` [2026-12-15]: a remark that the writer models are expensive | A cost remark without figures; not the cost data B3 excludes | Leave it unless "cost data" is read more widely |

## What changed in the scanner

`public_scan.py` keeps its findings (secrets, identifiers, public addresses, mail addresses) and its output format. These are the changes:

- It sorts every address-shaped match into a kind, as described above, and stderr ends with a count per kind, plus file:line examples with `--examples N`.
- `--own FILE` (default `~/.ssh/config`) loads our hosts' addresses at run time. Such an address is an `own-address` finding in any context, also where the same line would otherwise read as a DNS server or a resolved name.
- A new identifier, `cloud-internal-hostname`, catches the EC2 host name with or without its domain.
- An address shown elsewhere in the tree as a public service (a DNS server, a relay, a resolved name), or a mail address quoted from a public source, counts as public wherever else it appears.
- It reads all blobs through one `git cat-file --batch` process instead of one `git show` per file, so the whole tree takes minutes.
- The hand-kept `ALLOWED_VALUES` list is gone. The new rules cover its four entries.

`test_public_scan.py` has one positive case per kind (41 tests). They cover our own address in four contexts, including a DNS line and a resolved-name line, and they check that the public-service pass doesn't clear our own address. Neither file holds a literal address, so `ops_sync.scrub()` leaves both unchanged (checked).
