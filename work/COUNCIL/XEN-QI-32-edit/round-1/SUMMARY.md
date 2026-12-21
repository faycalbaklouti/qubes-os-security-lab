# Council XEN-QI-32-edit, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-32-edit/round-1/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The program learns only that the registers were in use, never their contents." WITH "It learns only whether they were in use, never their contents."
- REPLACE "I showed this on a bare-metal AMD Ryzen 7 9700X with stock settings (item 1)." WITH "I confirmed this on a bare-metal Ryzen 7 9700X (item 1)."
- DELETE "Other shared CPU resources pose the same concern."
- REPLACE "I booted the host 3 times with the default and twice with the option." WITH "I tested 3 default boots and 2 eager boots."
- REPLACE "My Xeon defaults to eager switching, so I forced lazy switching with `spec-ctrl=eager-fpu=0`." WITH "On my Xeon, I overrode the eager default with `spec-ctrl=eager-fpu=0`."
- REPLACE "Eager switching had no measurable cost on my Xeon or on the Ryzen." WITH "Eager switching had no measurable cost on either CPU."
- REPLACE "Exclude `main`: Xen 4.22, which R4.4 development uses, always switches eagerly since commit 70a6abd2cd and rejects the option." WITH "Exclude `main`: R4.4 development uses Xen 4.22, which always switches eagerly (70a6abd2cd) and rejects the option."

### Reader

1. **What is this about?**

   This is a request to reduce information leaks between qubes that share CPU resources, even with SMT disabled. It proposes enabling eager FPU switching on R4.3 and keeping unrelated qubes off the same Intel E-core cluster.

2. **What goes wrong today, and for whom?**

   On affected R4.3 systems, an unprivileged program can tell whether the previous qube on the same core used AVX registers, but can't read their contents. This was demonstrated with defaults on AMD and with an overridden default on the tested Xeon. Intel hybrid systems may also expose a shared L2 cache across qubes, but that wasn't tested on hardware.

3. **What does the change do?**

   It proposes enabling eager FPU switching by default on `release4.3` only, and changing scheduling on Intel hybrid CPUs to isolate E-core clusters. It doesn't propose changing the lock-hardening or CPU clock defaults.

4. **Why this approach?**

   Eager switching eliminated the observed AVX activity signal without a measurable slowdown on either tested CPU. Xen 4.22 already switches eagerly. The scheduling proposal addresses shared caches that disabling SMT alone doesn't isolate, but the choice of scheduling mechanism is still open.

5. **What would you check or ask before merging?**

   I'd check whether the R4.3 command-line change preserves the existing speculation controls and whether the performance results hold across other affected CPUs. I'd ask for a separate issue and hardware evidence for the hybrid scheduling proposal, including its effect on usable CPU capacity. The two proposals have different implementation and verification requirements.

6. **Which sentences would you skip?**

   - “Qubes OS disables simultaneous multithreading by default to keep qubes off sibling threads.”
   - “Qubes OS documents that it can't prevent all leaks between qubes.”
   - “My cost test was inconclusive.”
   - “It supersedes the original figures for the HWP `performance` preset and lock hardening.”
   - “Two got faster: the pinned qube-to-qube qrexec ping-pong by 2.6 to 2.8%, and two AVX-512 loops sharing one CPU.”
   - “Whether to document opt-in settings is a separate question.”

7. **Would you open “Testing and verification”?**

   There isn't a fold with that title. I'd open “Decisive lines from the re-check” to check which results came from stock settings and which required overrides. I'd also check the AMD cost proof before accepting the proposed default.
