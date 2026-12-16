# Council RESUBMIT-V3-gui-daemon-2-PR-195-body, round 1 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-2-PR-195-body/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "SELinux is disabled in dom0, so the failure has no runtime effect there." WITH "The failure has no runtime effect because dom0 disables SELinux."
- DELETE "Users still see the error on every update."
- REPLACE "The module requires `qubes_var_run_t`. Only the `qubes-misc` module from qubes-core-agent-selinux declares that type, and that package isn't installed in dom0." WITH "Only `qubes-misc` declares the required type `qubes_var_run_t`. Its package, qubes-core-agent-selinux, isn't installed in dom0."
- REPLACE "This change moves the five `filetrans_pattern` rules that use `qubes_var_run_t` into an `optional` block with its own `require`." WITH "Move the five `filetrans_pattern` rules for this type into an `optional` block with its own `require`."
- DELETE "Where `qubes-misc` is present, the resulting policy is unchanged."
- REPLACE "I tested on Qubes OS 4.3.2 in a KVM virtual machine, with SELinux disabled in dom0 as shipped." WITH "I tested on Qubes OS 4.3.2 under KVM with SELinux disabled in dom0 as shipped."
- REPLACE "With the official 4.3.20 package and with a build of `main`, semodule failed and the module wasn't in the store." WITH "With both the official 4.3.20 package and a build of `main`, semodule failed and the module was absent from the store."
- REPLACE "In a Fedora 41 policy store with `qubes-misc`, the binary policy is the same with the module from `main` and with this one, and without `qubes-misc` only this one loads." WITH "In a Fedora 41 policy store with `qubes-misc`, both builds produced identical binary policies. Without `qubes-misc`, only the patched module loaded."

### Reader

1. This fixes an SELinux policy installation error when installing or upgrading the GUI daemon in dom0. Five rules depend on a type supplied by a package dom0 doesn't have.

2. Users installing or upgrading `qubes-gui-daemon-selinux` in dom0 see a `semodule` error. The RPM installs, but the policy module doesn't. There's no runtime impact because dom0 disables SELinux.

3. It moves the five `filetrans_pattern` rules that use `qubes_var_run_t` into an `optional` block with its own `require`.

4. This lets the rest of the module install when the type is absent while retaining the rules where it's available. The qubes-core-qubesdb policy already handles the same dependency this way.

5. I'd check that the module installs without `qubes-misc` and that all five file transitions still work on an SELinux-enabled system with `qubes-misc` installed.

6. I skimmed these sentences:
   - “dom0 still gets this subpackage through `Requires: (qubes-gui-daemon-selinux if selinux-policy)`, so semodule rejects the whole module there.”
   - “The module then installs in dom0.”
   - “Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.”

7. Yes. I'd want to see whether the tests covered both cases, particularly whether the five transitions remain active where SELinux is enabled.
