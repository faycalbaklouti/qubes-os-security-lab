# Council RESUBMIT-V3-ISSUES-other-3-rust-vmm-221, round 2 (prose, rust-vmm/rust-vmm), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 51 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-rust-vmm-221/round-2/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Accessing guest memory through lazy Xen grant mappings can crash the calling process. This is the `MmapXenFlags::GRANT | NO_ADVANCE_MAP` mode, where grant pages are mapped only when accessed. Several accesses use the unmapped placeholder address instead of mapping the grant pages first:" WITH "With `MmapXenFlags::GRANT | NO_ADVANCE_MAP`, grant pages are mapped on access. Several operations use the unmapped placeholder address instead, which can crash the calling process:"
- REPLACE "`MmapRegion::get_slice` offsets the placeholder pointer, which starts at null, and Miri reports this as undefined behaviour." WITH "`MmapRegion::get_slice` offsets a null placeholder pointer, which Miri reports as undefined behaviour."
- REPLACE "`copy_to_volatile_slice` (including overlapping copies across grant pages) and atomic `load`/`store` dereference the placeholder, and the process dies with `SIGSEGV`." WITH "`copy_to_volatile_slice` (including overlapping copies across grant pages) and atomic loads and stores dereference the placeholder, causing `SIGSEGV`."
- REPLACE "so an array copy that crosses a page crashes." WITH "so cross-page array copies crash."
- DELETE " for the first case"
- REPLACE "But I tested with a dom0 process calling vm-memory directly, not with a backend." WITH "I tested vm-memory directly in dom0, not in a backend."
- REPLACE "I also ran the same cases on real grant pages, with a Fedora 44 guest on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) exporting 16 pages to dom0." WITH "For the live tests, a Fedora 44 guest on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) exported 16 grant pages to dom0."
- REPLACE "There the Qubes fork crashed on the atomic, cross-page array and overlapping copy cases and returned `Ok(0x100)` from `get_host_address`, and all four pass with the same fixes in" WITH "The Qubes fork crashed on atomic access, cross-page array copies and overlapping copies. `get_host_address` returned `Ok(0x100)`. All four pass with the same fixes in"
- REPLACE "I can't provide the DCO sign-off this project requires, so I've linked the patch here for a maintainer to take over." WITH "I can't provide the required DCO sign-off, so a maintainer would need to take over the patch."
- REPLACE "CRASH is the process dying with `SIGSEGV`." WITH "CRASH means `SIGSEGV`."

### Reader

1. This reports several bugs in vm-memory’s handling of Xen grant pages mapped on demand. Some operations treat an unmapped placeholder as a usable address, while array copies can map too few bytes. The author provides a patch, regression tests and results from live Xen runs.

2. Callers using `MmapXenFlags::GRANT | NO_ADVANCE_MAP` can encounter undefined pointer arithmetic, segmentation faults or an invalid host address reported as valid. The crashes were reproduced in vm-memory directly. The effect on a vhost-user backend is plausible but untested.

3. The patch maps the required byte range through guards before accessing memory, uses wrapping arithmetic for placeholder offsets and calculates array lengths in bytes. It adds regression tests for lazy grant mappings.

4. Lazy mappings need a guard to keep the requested pages mapped during access. Wrapping arithmetic avoids undefined behaviour when calculating offsets from the null placeholder. Mapping the full byte length covers arrays whose elements span multiple pages.

5. I'd check how the patch handles overlapping copies, whether guards remain alive for the entire access, and whether `get_host_address` now returns `HostAddressNotAvailable`. I'd also check that ordinary mappings retain their existing behaviour and clarify who can take over the patch under the DCO.

6. I skimmed these sentences:

   - “The file is unchanged on current main.”
   - “The patch adds `test_lazy_grant_*` tests in `vm-memory/src/mmap/xen.rs`.”
   - “For the live tests, a Fedora 44 guest on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) exported 16 grant pages to dom0.”
   - “Written with AI assistance: AI models found these bugs by code reading, wrote the patch and its tests, ran the mocked and live tests, and wrote this text, and nobody re-ran the tests by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines: mocked runs on main, live runs on the fork” to check which failures were reproduced upstream and which were demonstrated only on the Qubes fork.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-rust-vmm-221/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This reports a process crash in vm-memory. Accessing a lazily mapped Xen grant can trigger it.

2. The process accessing the mapping can crash. Which applications or configurations are affected is not stated.

3. Not stated.

4. Not stated.

5. Under what conditions does access crash the process? Can the reporter reproduce it reliably, and what behavior should callers expect instead?

6. None. I read the entire title.

7. Yes, if available. I'd look for a reproducer and evidence that the affected process survives the same access after the fix.
