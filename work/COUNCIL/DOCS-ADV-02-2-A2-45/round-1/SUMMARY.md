# Council DOCS-ADV-02-2-A2-45, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md: openai/gpt-6.3-astra | 33 cuts applied, 0 not found | - | - | 52 s |
| reader 45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-45/round-1/cut-45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md` (33 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If the kernel inside one of your HVM qubes is compromised, it can make the Xen 4.19 hypervisor follow a NULL pointer and stop the whole computer with every qube on it." WITH "A compromised HVM qube kernel can make Xen 4.19 dereference a NULL pointer, stopping the computer and every qube on it."
- REPLACE "By default the HVM qubes are `sys-net` and `sys-usb`, plus any Windows or other HVM qube." WITH "This affects `sys-net` and `sys-usb` by default, plus Windows and other HVM qubes."
- REPLACE "This was shown in an isolated nested Xen 4.19.6 test machine, not on a real Qubes desktop, and it is a crash only: no data was read or changed." WITH "An isolated nested Xen 4.19.6 test showed only a crash: no data was read or changed. It did not run on a real Qubes desktop."
- DELETE "It is still worth fixing quickly."
- REPLACE "One patch of the series, `0013`, is different: it is in the class of a Qubes bulletin and stays below the bar only because it was not triggered on a running hypervisor" WITH "Patch `0013` matches a Qubes bulletin class but falls below the bar only because it wasn't triggered on a running hypervisor"
- REPLACE "When a guest touches an emulated device, Xen first checks that the whole access fits inside that device's address window. The emulated IO-APIC owns a window of only 256 bytes." WITH "Xen checks whether the entire access fits in the emulated IO-APIC's 256-byte address window."
- REPLACE "Xen notices this and marks the guest as crashed, which is correct." WITH "Xen correctly marks the guest as crashed."
- REPLACE "The only guard is an `ASSERT`, and release builds, including the one Qubes ships, leave `ASSERT`s out." WITH "Release builds, including Qubes', omit the only guard, an `ASSERT`."
- REPLACE "The fault is always a read or write near address 0 (`NULL + 0x18`). While Xen runs an HVM guest, that address range is not mapped, so the result is always a fatal fault." WITH "The read or write at `NULL + 0x18` always faults fatally because that address is unmapped while Xen runs an HVM guest."
- DELETE "On a default install that is `sys-net` and `sys-usb`, and Windows and other HVM standalone qubes as well."
- REPLACE "It also makes `vioapic_read()` and `vioapic_write()` check at run time that an IO-APIC was found, and otherwise refuse the access." WITH "`vioapic_read()` and `vioapic_write()` also reject accesses at run time if no IO-APIC was found."
- REPLACE "The run was live and nested, with help from the test set-up: a small custom PVH dom0 created the guest with raw hypercalls, with no libxl, no stubdomain QEMU and no real Qubes dom0." WITH "A small custom PVH dom0 created the guest with raw hypercalls, without libxl, a stubdomain QEMU or a real Qubes dom0."
- REPLACE "The source-bound ASan/UBSan test `t11` runs the unmodified Xen source in a user-space harness, in the release-build configuration." WITH "ASan/UBSan test `t11` runs unmodified Xen source in user space with the release configuration."
- DELETE "To read the nested logs, note what a hostile review found."
- DELETE "That line does not tell the two runs apart."
- REPLACE "The deciding signal is the Xen panic: present before the fix, absent after." WITH "Xen panicked only before the fix."
- REPLACE "This rule explains the placement of `0012`, and of `0001`, `0002`, `0003` and `0014`, only." WITH "This rule applies only to `0012`, `0001`, `0002`, `0003` and `0014`."
- REPLACE "The IO-APIC crash `0012` has none, because the XSA tracker marks such denial of service" WITH "The IO-APIC crash `0012` has no matching bulletin because the tracker marks such denial of service"
- REPLACE "The kernel of **every default Qubes PVH and HVM qube** can reach it (`untrusted`, `work`, `personal`, `sys-firewall`, `sys-whonix`, `sys-net`, `sys-usb`)." WITH "The kernel of **every default Qubes PVH and HVM qube** can reach it."
- REPLACE "Only PV guests can reach it, which on Qubes means a device-model stubdomain that is already compromised." WITH "Only PV guests can reach it: on Qubes, an already compromised device-model stubdomain."
- REPLACE "A hostile review notes that the mitigation is only partial on 4.19, whose `memory_type_changed()` lacks newer upstream conditions." WITH "The mitigation is partial on 4.19 because `memory_type_changed()` lacks newer upstream conditions."
- REPLACE "That includes a bzip2 heap write overflow, and an LZ4 multi-chunk write overflow that a hostile review found." WITH "These include a bzip2 heap write overflow and an LZ4 multi-chunk write overflow."
- REPLACE "A hostile review extended the fix to delayed live-update requests and to stale stubdomain target links." WITH "The fix also covers delayed live-update requests and stale stubdomain target links."
- DELETE "It is a follow-up from a hostile review."
- REPLACE "An earlier note here said that a hostile review showed it cannot read out of bounds. A later review found that too strong, because the old code copied the path before checking it, so a concurrent reader might in theory read past the shared buffer. That was not tested." WITH "The earlier claim that out-of-bounds reads were impossible was too strong. The old code copied the path before checking it, so a concurrent reader might read past the shared buffer. This was not tested."
- DELETE "They are exactly the qubes that Qubes already treats as likely to be compromised."
- REPLACE "This reduces exposure by construction, because PVH guests are created without these emulated devices, but it was not tested as a mitigation." WITH "This should reduce exposure, but the mitigation was not tested."
- REPLACE "There was no test on a real Qubes dom0, and none with libxl, a stubdomain QEMU or an ioreq server." WITH "No test used a real Qubes dom0, libxl, a stubdomain QEMU or an ioreq server."
- REPLACE "The package freshness of the live Qubes OS 4.3.2 lab (`latest` + `security-testing`) was not checked by this lane or its reviewers." WITH "Neither the audit nor its reviewers checked whether the live Qubes OS 4.3.2 lab had current `latest` and `security-testing` packages."
- REPLACE "This audit found the bug independently and reported it on 10 December, but XSA-549 (CVE-2026-142566) credits someone else." WITH "This audit found the bug independently, but XSA-549 (CVE-2026-142566) credits someone else."
- REPLACE "A separate check asked whether these Xen bugs could give a guest control of Xen's instruction pointer (`RIP`). They can freeze domain creation or crash the host on an unmapped NULL-pointer data read (`cr2=0x18`), but no tested case took over the instruction pointer, before or after the fixes (`PC_CONTROLLED = 0`)." WITH "These Xen bugs can freeze domain creation or crash the host on an unmapped NULL-pointer data read (`cr2=0x18`). No tested case gave a guest control of Xen's instruction pointer (`RIP`) before or after the fixes (`PC_CONTROLLED = 0`)."
- REPLACE "The proof files its result as Class A1 / A2 / B / C:" WITH "The proof reports Class A1 / A2 / B / C:"
- DELETE "So all 18 patches have completed dual `claude-fable-5-2` and `gemini-4-carbon` reviews."

### Reader

1. This advisory describes how a compromised HVM qube can crash Xen and stop every qube on the computer. It explains the upstream fix, what the audit demonstrated in nested Xen, and why Qubes excludes this kind of denial of service from its security bulletins. It also covers 18 other Xen fixes.

2. A compromised kernel in `sys-net`, `sys-usb`, Windows or another HVM qube can crash the entire host by making a memory access that crosses the emulated IO-APIC's address boundary. Normal PVH qubes cannot trigger it. The advisory says Qubes packages still lack the upstream fix as of 18 December 2026.

3. Upstream XSA-549 rejects the offending access without crashing the guest. The repository's patch `0012` crashes the offending guest but stops Xen from processing the invalid access further. It also adds checks for a missing IO-APIC.

4. Xen already detects the invalid access. Rejecting it at that point prevents the emulator from dereferencing a NULL pointer. The upstream fix is preferable because it also keeps the guest running.

5. I'd check four things before merging:
   - The verification instructions require the guest to crash, but XSA-549 explicitly avoids crashing it. What should each patched build produce?
   - The status table says other HVM qubes can switch to PVH, but the workaround section limits that advice to certain Linux qubes. Can the table state the same conditions?
   - Does the build evidence cover 18 patches or 19? What does `0019` fix?
   - Which running Xen version confirms that the fix is active after an update? Checking the installed RPM alone doesn't establish that the machine booted it.

6. I would have skipped these sentences:

   - “A hostile review removed an `ASSERT_UNREACHABLE()` from the first draft of this check.”
   - “Another hostile review traced what happens after the fix when a device model (an "ioreq server") also covers the address.”
   - “One reviewer repeated the post-fix run on its own rebuild.”
   - “The IO-APIC crash `0012` has no matching bulletin because the tracker marks such denial of service "No", as it did for XSA-463.”
   - “A hostile review found three bugs in the first draft and fixed them: memory quota charged to the wrong domain, a re-entrant store check that freed memory still in use, and a dangling live-update state.”
   - “The reviews confirm the patches and the placement; they do not demonstrate any security impact, so nothing here should be promoted on their strength.”
   - “The review of all 19 patches was a code and policy review by one model: no live Qubes or nested-Xen run, and it did not make the `0001` or `0013` races happen.”
   - “This audit found the bug independently, but XSA-549 (CVE-2026-142566) credits someone else.”

7. There is no collapsed “Testing and verification” section in the rendered page. I would open one to check which fix the nested test exercised and how long Xen remained alive afterward. The pre-fix harness also printed `PASS`, so the actual fault and shutdown traces matter more than the harness verdict.
