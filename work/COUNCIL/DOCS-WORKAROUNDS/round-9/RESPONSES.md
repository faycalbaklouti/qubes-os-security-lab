# Round 9 (15 December 2026, 21:45 UTC): responses

## What happened in this round

`council.py` ran GPT 6.3 Astra (215 s, 4 blocking and 10 non-blocking points) and Gemini 4 Neon (446 s, 2 blocking and 7 non-blocking points). Gemini 4 Carbon reached the 900-second limit without an answer. The round is blocking: two valid critiques from two families, 6 blocking points. Every point is answered below.

The answers and revisions were written by Claude Opus 5.5 (writer gate of 21:10:56 UTC, rule of 15 December). `git diff --shortstat` against the round-9 input: page 29 insertions and 21 deletions, record unchanged. The page diff against the tracker base went from 1721 insertions and 490 deletions to 1726 and 487. `check.py`: all 85 original blocks unchanged and in their sections, 38 new blocks, no link target dropped, no anchor unresolved, 72 old inline strings gone, as before this round. `style-check`: 0 FAIL, 1 WARN (S6 on the `Models used:` line). `render_md.py --check`: 0 errors. Tables at 390 px: none scrolls sideways.

All four of GPT's blocking points are in inherited text of one kind, which round 8 already found in section 7: a check that hides its errors, so that a failed read looks like a clean result, or like a finding. So this revision went through all 27 command blocks that hide errors (`2>/dev/null`, `|| true`, `wc -l`, `grep -q`), not only the four named:

- The checks whose clean result a failed command can fake now say so beside the command: section 7 (round 8), section 11 twice, 18.4, and section 20 twice.
- 17.3 says that a failed read also prints `AFFECTED`, and that this is no reason to change PAM.
- The other blocks print a finding, or every qube, so a failed read shows up as a finding or a gap rather than as a clean result. One sentence in the introduction covers them: "Many of them hide error messages, for example when a feature isn't set, so an empty result counts only if the commands themselves worked."
- Section 5's fallback message "No expire rules stored on disk" was checked on the test system: as the normal dom0 user, who is in the group `qubes`, the page's `grep` read the files and exited with status 1, no match and no error (`/var/lib/qubes` is `2770 root:qubes`). The intro sentence covers setups where that user can't read them.

## GPT 6.3 Astra

### Blocking

1. Section 11, which policy copy counts, and what the searches miss. Accepted, together with Neon's point 5. The text now reads: "These searches are a starting point. No output means only that no line starts with `qubes.Gpg`. A rule for the service `*` can still allow it, and so can an `!include-service` line or a file included from elsewhere. dom0 sorts the policy files of `/etc/qubes/policy.d/` and `/run/qubes/policy.d/` together by name, and the first rule that matches a call decides. A file in `/run/qubes/policy.d/` replaces one of the same name in `/etc/qubes/policy.d/`." (`load_policy_dirs`: the `/run` copy is taken first and the `/etc` copy of the same name is skipped, before the sort; `sources-round-8.md`.) Read errors: the two `grep -rn` lines don't hide their errors; the `cat` of the legacy file hides only "No such file", which is the normal case on Qubes OS 4.3.
2. Section 11, the GnuPG check hides errors. Accepted. Before "no output is the good result" the text now says: "The check hides the error messages of GnuPG. So run `gpg --batch --list-keys` and `gpg --batch --export-ownertrust` once on their own, as the same user, and make sure that neither prints an error. Only then is no output the good result." Verify: "Run the check in the vault again, after the same two GnuPG commands." The block stays as it was tested.
3. 17.3, a failed read prints `AFFECTED`. Accepted: "Run this in a root shell, which `sudo -i` opens, so that it can read the key file. If `grep` can't read the file, it prints an error and the check also prints `AFFECTED`. Don't change PAM because of that result." The block is unchanged; its `grep` shows its own error, because only the `rpm -q` line before it hides errors.
4. Section 20, a failed bind mount gives 0. Accepted. Am I affected?: "If the bind mount or the search prints an error, the search lists nothing, and the check can't tell." Verify: "As root in the template. Run the commands one at a time, and stop if one of them prints an error. A count of 0 shows that the key is gone only if the bind mount and `find` worked."

### Non-blocking

1. 0A, the subject of the kernel condition, and a split. Fixed: "The `kernelopts` commands below work only if dom0 provides the kernel of the net qube, which is the default." The paragraph is split before "Before you change anything". With Neon's blocking point 2, the `modprobe.d` paragraph now says that it also works with the qube's own kernel.
2. 21.2, the `custom-persist` exception first. Fixed: Layer 2 now says, before the `/rw` steps: "If `custom-persist` is enabled, put the file into `/etc/qubes/qubes-firewall.d/` of the template instead of the path below. Then every qube of that template that runs `qubes-firewall` loads it too." Source: `qubesagent/firewall.py` `run_firewall_dir` reads `/etc/qubes/qubes-firewall.d` always and `/rw/config/qubes-firewall.d` only without `custom-persist`; `qubes-firewall.service` has `ConditionPathExists=/var/run/qubes-service/qubes-firewall`.
3. Section 7 pronoun, both directions, 18.4. Fixed: "To see errors from the listing, run ..." and "If you used both delete commands, check the destination address as well, with `-d $IP` in place of `-s $IP`." 18.4 Am I affected?: "The commands hide the error messages of `conntrack`, so an empty result means that there are no entries only if `sudo conntrack -L` works in that qube."
4. Section 3, line 514. Fixed: "No output makes this check inconclusive."
5. Top, "installs it too". Fixed, with Neon's point 4: "It has the fixes of QSB-126 and QSB-130 and adds the one for XSA-552 ... The command above enables a repository that has it. After the update, check `rpm -q xen-hypervisor` and restart dom0."
6. 0D. Fixed: "No qube triggered either in our tests on a Qubes host"; the two conditions are separated, with Neon's blocking point 1; "by guest physical address".
7. 0G, line 318. Fixed: "No Qubes OS 4.3 package through `4.19.6-9` fixes this bug. The test ran on `4.19.6-6`, and [0E] lists what each later package adds."
8. 18.5, "The fixed package keeps that chain". Fixed: "The proposed fix keeps that chain."
9. to 11. Record, structure, mechanical checks: kept, as the critic asks. The `Models used:` lines name Gemini 4 Carbon for its completed reviews of rounds 1, 6 and 7, not for rounds 8 and 9.

### Choice

B and C, as before. Failure conditions now stand beside the commands, and inconclusive results are named as such.

## Gemini 4 Neon

### Blocking

1. 0D, Am I affected? still framed XSA-552 as a candidate condition. Accepted: "A missing `EAGER_FPU` setting only matches the condition that the first candidate names, and it doesn't show that your hardware can be attacked. The second one is clearer. XSA-552 says that Xen 4.18 and later are vulnerable on x86, through any guest with more than one vCPU. Qubes OS 4.3 uses Xen 4.19, so you are affected if `rpm -q xen-hypervisor` in dom0 shows a version before 4.19.6-9 and the second command lists a qube with `VCPUS >= 2`." The opening keeps "No qube triggered either in our tests on a Qubes host".
2. 0A, "They" covered the `modprobe.d` variant too. Accepted, as GPT's point 1. The `modprobe.d` paragraph now reads: "You can use a `modprobe.d` file instead, which nobody tested. Unlike `kernelopts`, it also works with a kernel of the qube's own distribution, if `xen-netback` is a module there."

### Non-blocking

1. 0D Workaround and Verify. Fixed. Workaround: "For XSA-552, install `xen-hypervisor` 4.19.6-9 or later and restart dom0. On 15 December 2026 it was only in the dom0 testing repositories, and [Install the official updates first] shows how to use one. If you use Anti Evil Maid, reseal your secret afterwards. The advisory names no mitigation." Then: "For the first candidate there is no verified workaround, so don't change Xen boot options or qube settings because of it." The note on the removed `vcpus 1` commands stays. New Verify, as in 0E: "In dom0, `rpm -q --last xen-hypervisor` shows 4.19.6-9 or later, and `uptime -s` shows a boot time after that install time."
2. 0D Permanent fix. Fixed: "by guest physical address", and "If you build Xen yourself, use the XSA-552 patches, not ours."
3. 0D opening, "two vCPUs". Fixed: "in a qube with two or more vCPUs".
4. Top, time zone, restart, earlier fixes. Fixed: "by 21:00 UTC on 15 December 2026", the restart, and "It has the fixes of QSB-126 and QSB-130" (4.19.6-9 is 4.19.6-8 plus the two XSA-552 patches; `xen.spec.in` lists `0510-xsa543`, `0511-xsa537`, `0512-xsa538`).
5. Section 11, the directories by name, the override, includes. Fixed, as GPT's blocking point 1.
6. 0A, which template for `modprobe.d`. Fixed: "For a named disposable, that is the template of its disposable template." Undo: "delete it in the template where you put it, and shut that template down."
7. Section 7 pronoun. Fixed, as GPT's point 3.

## Gemini 4 Carbon

No answer: timeout at 900 s.
