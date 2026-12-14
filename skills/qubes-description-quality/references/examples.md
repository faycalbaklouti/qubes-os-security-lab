# Models to imitate

Each model is a real item of ours, filtered to the budget. The facts come from the original; nothing was added. The full before/after comparisons, with what was cut and why, are in `FEEDBACK-ANALYSIS.md` section 6 of the QUALITY-SKILLS-20261214 lane. Proof links are shown as `(proof link)`. Use the real tracker permalink.

## 1. Bug-fix PR (merged the next day): qubes-core-admin#1009, 146 visible words

Title: `pci: do not enable no-strict-reset/permissive for False`

> The libvirt PCI template tested the string options `permissive` and `no-strict-reset` for truthiness, so `False` enabled them. `False` is documented as accepted in `qvm-device(1)`, and it is what Salt's `qvm.prefs` (`pci_strictreset: true`) stores. Both options are now read like boolean properties: `1`, `yes`, `true`, `on` (any case) enable the option, anything else leaves it off.
>
> The new test renders the domain XML for ten values. It fails for `False`, `false`, `0` and `no` before the change and passes after. pylint, `black -l 80` and mypy report nothing new.
>
> R4.3 is affected; the commit cherry-picks cleanly onto release4.3.
>
> Fixes QubesOS/qubes-issues#11357
>
> Written with AI assistance.

The posted text also had "It merges cleanly with every open PR that still applies to main, including #982, #941, #921, #899 and #876." That sentence fails D2.5. It was dropped here.

## 2. Security-fix PR: qubes-core-admin#1029, filtered from 853 to 225 visible words

> Changing the net qube of a running HVM that uses its emulated network card, such as Windows without the Qubes Windows Tools network driver, doesn't move its traffic. The qube keeps using the old net qube, even after netvm is set to none, while `qvm-prefs` and Qube Manager show the new value. With this change qubesd refuses the change until the qube is shut down, as suggested in QubesOS/qubes-issues#10459.
>
> Security grounds: a user who moves a running qube to sys-whonix, a VPN qube or no network to cut it off is shown a route its traffic doesn't take.
>
> The emulated card uses a vif of the stubdomain, and a netvm change only moves the guest's own PV vif. So the check refuses only while the stubdomain still has a vif, and HVMs with PV network drivers still switch while running. A `default_netvm` change checks every affected qube before detaching any.
>
> Tested on Qubes OS 4.3.2 with a Fedora HVM that has only its emulated card. On stock, `qvm-prefs test-hvm netvm ''` exits 0 and 18 packets still reach the old net qube in the next 20 s. With this change it exits 1 and netvm is unchanged. PV qubes and PV-driver HVMs still switch. Not tested with a Windows guest. Record: (proof link)
>
> Related to QubesOS/qubes-issues#6829
>
> Written with AI assistance.

## 3. Minor bug issue: qubes-issues#11331, filtered from 466 to 213 visible words

Title: `qrexec-daemon: an unmatched MSG_SERVICE_CONNECT logs the wrong ident [bug:low]`

    ### Qubes OS release
    Qubes OS 4.3.2 (qubes-core-qrexec-dom0 4.3.15). The code is the same on `main`.

    ### Brief summary
    When qrexec-daemon receives a `MSG_SERVICE_CONNECT` for an ident that no call is waiting for, it logs the ident of an unrelated call instead of the one it received. With all 256 pending-call slots in use, building that line reads one element past the array. Only dom0 processes can reach this socket, so it is a correctness bug, not a security issue.

    ### Steps to reproduce
    1. Leave a few calls from a qube (here `work`) waiting at an `ask` prompt.
    2. In dom0, save the script below as `connect.py` and run `python3 connect.py work`. It sends a connect for an ident nobody waits for.
       (7-line script)
    3. `grep 'not requested or already handled' /var/log/qubes/qrexec.work.log`

    ### Expected behavior
    `Connection with ident L3UNMATCHED not requested or already handled`

    ### Actual behavior
    `Connection with ident SOCKET196 not requested or already handled`

    ### Additional information
    The log line uses the loop's slot instead of the received ident (`daemon/qrexec-daemon.c:611`). The out-of-bounds read needs all 256 slots, which a default dom0 can't reach (about 30 pending prompts). It was shown only under UBSan. Fix and test: QubesOS/qubes-core-qrexec#256.

    Written with AI assistance.

## 4. Issue whose PR carries the explanation (ben's steer: "sometimes an issue is better explained with a PR")

This one shows the shape only. It was built from the symptom in qubes-core-admin#1030's description. The version and the two steps are illustrative: take them from the real run, and run the steps as written before filing.

    ### Qubes OS release
    Qubes OS 4.3.2 (qubes-core-dom0 4.3.53-1).

    ### Brief summary
    Backing up dom0 fails with "Failed to get backup summary: insufficient permissions" when any file in dom0's home is immutable (`chattr +i`).

    ### Steps to reproduce
    1. In dom0: `touch ~/x && sudo chattr +i ~/x`
    2. Open Qubes Backup and select dom0.

    ### Expected behavior
    The backup summary is shown.

    ### Actual behavior
    "Failed to get backup summary: insufficient permissions".

    ### Additional information
    Cause and fix: QubesOS/qubes-core-admin#1030.

    Written with AI assistance.

## 5. Revision reply after a maintainer's design request

This one shows the shape only, for a revision that would implement marmarek's design on qubes-core-admin-linux#254. That revision hasn't been done.

> I've reworked it as you describe: qubes-dom0-update now exports the keys of the enabled repositories to a keyring, qubes-receive-updates refuses packages without it, and the keyring is removed after the update. Same tests as before plus one for a disabled repository's key; record: (proof link)

Under 60 words: what changed, and where the proof is. No thanks paragraph, no restated review, no list of every file touched.

## 6. Answer to a maintainer's question ("Could you provide a reference to documentation for this?")

> It's documented in <document and section>: <link>. The code that does it is <file> line <N>: <permalink to a fixed commit>.

Give the reference first, then at most one sentence saying what it shows. Open the link and check that it says exactly what the sentence claims before posting. If no document or code line backs the claim, say so and withdraw or correct the claim in the issue body.
