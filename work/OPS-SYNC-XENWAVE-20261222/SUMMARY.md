All 13 backup mappings are staged. All 42 tests passed. Only nine input names had snapshots available for scanning. The current workstation files remain unverified.

The script in `staged/` adds four tools and nine state files to `FILES`. The diff adds 13 lines and deletes none. It leaves the scrubber and all other exports alone. Git accepts all destinations and the sync script retires none of them.

The last tracker commit for this file was `8e05332a133375fc750b30d441e815880ae90b85` on 22 December 2026. The working copy matched blob `85610826b9afb403cfaeadb1868c14b0651c8f21` before staging and matched the saved base at delivery. Compare the workstation source with the base before applying this diff. The tracker copy is itself a scrubbed export.

## Checks

The diff applies without fuzz in the lane. Its output matches the staged file byte for byte. Reverse application also passed. The test for restore paths failed for all 13 names on the original and reversed copies. It passed on the staged copy.

Python 3.12.3 compiled both staged files. The 32 existing sync tests and eight scanner tests passed on the base. Both hosts passed all 40 plus the two new tests as unprivileged users. The tests check unique destinations and compilation, not the presence of live data.

From the lane directory on the lab host:

```sh
git -C base apply --check --whitespace=error ../diffs/ops_sync.diff
git -C staged apply --check --reverse ../diffs/ops_sync.diff
cd staged
GIT_MASTER=1 PYTHONPATH=../base python3 -B test_ops_sync_xenwave.py -v
```

```text
Ran 42 tests in 1.504s
OK
```

## Input scan

I ran `scrub()` with each export path and scanned the resulting temporary Git tree with `public_scan.py`. The nine files had no address matches or scrubber changes. The queues refer to the ledger under the user's home directory. The scripts refer to the lane, lab, agent and system directories. Those paths are needed to run them. I found no reason to change the scrubber for these copies.

```text
scanned 9 text files under ops/ at a0e776f4f66a7b50bda71edd27f6593ee8fa2e12: 0 hits
scanned 2 text files under ops/ at 5fea595640aaf3a4d0ef55ea6080fa954802b4a5: 0 hits
```

The second tree contains the staged script and its test. `NOTES.md` lists the sources for the first tree and the byte comparison command.

An alternate copy of the instructions was an HTML page, not the Markdown file. The scrubber removed an IPv6 address and an email from that page. I did not count it as an input.

The local ledger was empty. I did not access the workstation, load its private address list, run the full sync or publish anything. I couldn't find these four files on either host:

- `xenqi.queue`
- `xenwave-variant-gaps.json`
- `xenwave.main.held`
- `xenwave.pilot.held`

To finish the input check, supply a separate directory with fresh copies of all 13 files. From `staged/` run:

```sh
GIT_MASTER=1 PYTHONPATH=../base python3 -B test_ops_sync_xenwave.py --scan-copy /path/to/ledger-copy
```

This checks the copied files only. It refuses incomplete input and requires the scanner to read all 13 text files with no hits. I checked those controls with four stand-ins and a synthetic token. They do not establish that the missing files are clean. The workstation's normal prepublication checks still apply.

## Lane record

skills loaded: clear-human-communication, qubes-code-quality, qubes-description-quality, programming, git, omo-relay, bun 2026-12-22 19:04 UTC

The transcript showed one model. No subagents or independent review.

Models used: inspection by GPT-6.3 Astra, code by GPT-6.3 Astra, self-review by GPT-6.3 Astra, tests and scan by GPT-6.3 Astra, notes by GPT-6.3 Astra.
