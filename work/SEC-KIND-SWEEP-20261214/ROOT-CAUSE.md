# Root cause of mis-filed `[bug:*]` tags and rule fixes

## 1. Why QubesOS/qubes-issues#11350 was filed as `[bug:high]`

### Decision for #11350 (and its fix PRs #83 and #712)
- **Kind and priority:** `[sec:high]` on `QubesOS/qubes-issues#11350`, `QubesOS/qubes-builder-archlinux#83`, and `QubesOS/qubes-core-agent-linux#712` (replaces `[bug:high]`). Maintainers already labeled `#11350` `security`, `P: major`, `C: Arch Linux`, `community template`, `affects-4.3`.
- **Four grounds:**
  - **Attacker and what they control:** anyone who downloads the public Arch template RPM to extract the shared pacman master secret key and intercepts mirror traffic, or any compromised AppVM sharing that template (which can read the key from the underlying template rootfs via `mount --bind`).
  - **Boundary crossed:** breaks package-signing integrity across every installation of that template build and between sibling AppVMs sharing the template; `pacman` accepts arbitrary attacker-signed packages under `SigLevel = Required`.
  - **Precondition:** every user of all 8 published R4.2, R4.3, and devel Arch Linux community templates built since `qubes-builder-archlinux` `f077e5e` (100% of Arch template users, high damage -> `high`).
  - **What was shown:** live on bare-metal Qubes OS 4.3.2 with signed `qubes-template-archlinux-4.3.0-202608190001` installed via `qvm-template`, extracting `3FF924EEA0351AFC5418560C1EFEB636D53371BA` from the public RPM and signing a local repository caused `pacman -S` (`SigLevel = Required`) to install the attacker-signed package (`rc=0`); after re-keying (or `#712` upgrade), `pacman` refuses it (`rc=1`), and `#83` stops new template builds from writing the key to disk.

### Verbatim judge record
The title tag `[bug:high]` was assigned on 2026-12-12 14:00 UTC by lane `SFX` (`/srv/qubes-lab/runs/completion-20261212/SFX/judge.py`, line 28; recorded verbatim in `SFX/decisions.json` lines 439, 1902, 1913 and `SFX/plan.md` lines 56-58):

> `s(QI+"11350 QubesOS/qubes-builder-archlinux#83 QubesOS/qubes-core-agent-linux#712", "bug", "high", "Published Arch template ships the pacman master secret key; maintainers labelled it P: major. Not \`sec\`: marmarek said community templates are outside security support.")`

**Exact failure:** `SFX/judge.py` read marmarek's 10 Dec comment (`"FYI community templates are not covered by security support, so there will be no QSB for this one. But (if correct) this definitely want fixing."`) as meaning `#11350` had no security impact. Whether the Qubes Security Team covers a component with a QSB is a support-policy decision, not a technical verdict on whether a vulnerability crosses a security boundary for everyone who installs that component.

## 2. Systemic root causes across all 44 mis-filed items

Auditing all 182 open `[bug:*]` items uncovered five recurring defects in how `SFX/judge.py` and several post-SFX submission judges chose `bug` instead of `sec`:

| # | Root cause | Mechanism & source | Items | Examples |
|---|---|---|---:|---|
| 1 | **Equating QSB / security support with `sec`** | Treated "outside Qubes security support / no QSB" or "privacy label, community template" as `bug`. | 4 | `#11350`, `builder-archlinux#83`, `core-agent-linux#712` (`SFX/judge.py:28`); `addon-whonix#32` (`SFX/judge.py:58`) |
| 2 | **Using internal tracker folders or advisory presence as a proxy for `sec`** | `SFX/judge.py` mapped `advisories/01-in-qubes-threat-model-qsb/` to `sec` and `advisories/02-outside-threat-model-worth-fixing/` (or "not in a tracker advisory") to `bug`, even for maintainer-`security` issues and live firewall/crypto/split-ssh bypasses. | 12 | `#11391`/`builderv2#273` ("folder 02", despite `security` + `P: major`); `#11396`/`split-ssh#3` ("Not in a tracker advisory, so not `sec`", `SFX/judge.py:50`); `#11358`/`#543` ("folder 02", while companion `#1032` is `[sec:low]`); `#11386`/`#15`; `#11376`/`#711`; `#11372`/`#1015` |
| 3 | **Blanket fallback of pre-suffix `[low priority]` tags to `bug:low`** | `SFX/judge.py:140-141` defaulted every `[low priority]` title without a manual override to `bug:low` (`"Existing [low priority] tag; tracker rates it LOW or hardening."`) without checking kind. | 8 | `arkenoi/qubes-dispvm-fetch#1/#2`, `Whonix/qubes-whonix#10/#11`, `Kicksecure/tor-control-panel#6/#7`, `#11387`/`qubes-gentoo#41` |
| 4 | **Stale pre-E2E tags never re-judged after live proofs landed** | `SFX` ran at 2026-12-12 14:03 UTC and rejected items from `sec` because only Wine, container, or mocked tests existed then. Hours later (14:57-19:40 UTC and Dec 13), live Windows 11, booted TPM 2.0 VM, bare-metal dom0, and real-Tor Whonix 18 E2E proofs landed on the PRs, but nobody re-judged the title tags. | 13 | `#11363`/`#20`, `#11364`/`#21`, `#11382`/`#49`, `#11392`/`#102`, `Whonix/onion-grater#15/#16`, `Whonix/Whonix-Installer#4/#5`, `palainp/qubes-mirage-dnshole#12` |
| 5 | **Demoting kind (`sec` -> `bug`) instead of lowering priority for opt-in / rare / community scope** | Judges treated uncommon topologies, opt-in flags, narrow preconditions, or missing maintainer `security` labels as reasons to choose `bug` instead of `sec:low` or `sec:mid`. (Same failure mode `PRIO-PARANOID` corrected on 14 Dec.) | 7 | `core-agent-linux#714`, `core-agent-linux#715`, `core-admin#1021`, `gui-daemon#201`, `mirage-firewall#239`, `arkenoi/qubes-win-idd-driver#10/#11` |

## 3. Exact rule text to add

### A. Priority judge instructions (add to `AGENTS.md` rule 7b, `BRIEF.md` "Title suffix and qubes-issues templates", and `JUDGE-QUEUE/README.md`)

Add the following paragraph directly under the definition of `kind` and `priority`:

```markdown
- **Kind vs. support status, folder placement, and rarity (hard rules for every priority judge):**
  1. **Security impact is independent of QSB / security-support coverage.** Decide `sec` vs. `bug` strictly from demonstrated security impact under that component's or project's threat model (whether all four grounds of D4.1 are backed by evidence), never from whether the Qubes Security Team issues a QSB or covers the component under security support. Community templates, build/installer tools, opt-in addons, and sibling projects (Whonix, Kicksecure, Mirage, Heads, community Qubes tools) take `sec` whenever a demonstrated vulnerability crosses their trust boundary.
  2. **Never use internal tracker folders, advisory presence, or prior priority prefixes as proxies for kind.** `advisories/02-outside-threat-model-worth-fixing/` holds below-QSB, opt-in, build-time, and sibling-project findings, many of which are genuine `sec` items. Never write a rule such as "folder 02 -> bug", "not in a tracker advisory -> bug", or "existing `[low priority]` -> `bug:low`". Judge every item on its own demonstrated four grounds.
  3. **Rarity, opt-in status, and narrow preconditions lower priority (`high` -> `mid` -> `low`), never kind.** A demonstrated trust-boundary break in a rare, opt-in, or community feature is `sec:low` or `sec:mid`, not `bug`. Conversely, do not upgrade an item to `sec` if any of the four D4.1 grounds is undemonstrated, or if the impact is DoS-only, dom0-on-dom0, or intra-VM root-on-root.
  4. **Re-judge kind when new E2E proof lands or companion items change.** If an item stayed `bug` only because live/E2E verification was missing, re-judge its title tag when the live proof lands. Keep an issue and its companion PR(s) on the same `[kind:priority]` tag unless one fixes only a subset of the issue.
  5. **Cross-check maintainer labels.** If maintainers already applied `security` or a `P: major` / `P: default` / `P: minor` label on an issue, verify your tag against those labels: never demote a maintainer-labeled `security` issue to `bug` over support status, and do not set a lower priority tag than a maintainer's `P: major` unless new evidence actually narrows or refutes the claim.
```

### B. Description skill D4 and D6 (`/root/.omo/agent/skills/qubes-description-quality/SKILL.md`)

1. **In `## 4. Priority and security grounds (D4)`, append to `D4.1` (after the existing paragraph):**

```markdown
  Judge `sec` strictly by demonstrated security impact under the target project's or component's threat model, never by whether the project provides security support or issues a QSB: a community template, build tool, opt-in addon, or sibling project still takes `sec` when all four slots are demonstrated. Never use internal tracker folder placement (`folder 01` vs. `folder 02`), absence of a tracker advisory, or an older `[low priority]` prefix as a proxy for `bug`. When live or end-to-end proof lands for an item previously held at `bug` for lack of proof, re-judge its tag and keep companion issues and PRs synchronized.
```

2. **In `## 4. Priority and security grounds (D4)`, append to `D4.2` (after the existing paragraph):**

```markdown
  Rarity, opt-in status, community-tool scope, and narrow preconditions lower priority (`high` -> `mid` -> `low`) within `sec`; they do not turn a demonstrated trust-boundary break into `bug`. When maintainers have already labeled an issue `security` or `P: major` / `P: default` / `P: minor`, check the tag against their labels so our title suffix does not contradict or silently downgrade maintainer triage unless new evidence refutes the claim.
```

3. **In `## 6. The hard filter (D6)`, row 11, replace with:**

```markdown
| 11 | A `sec` item has the grounds paragraph with every slot backed by evidence (and is not DoS-only / same-domain); kind was judged by demonstrated threat-model impact rather than QSB/support status, folder placement, or rarity. A `bug` item makes no security claim (D4.1, D4.2) |
```
