# Whonix: safety rails against connecting an anonymous qube to the wrong network

| | |
|---|---|
| **Severity** | LOW, hardening. An earlier HIGH label and "in threat model" claim were both rejected by review. |
| **Why this is not a security bulletin** | Nothing here can be triggered by an attacker. Every case starts with the dom0 user choosing a wrong setting. The patch makes those mistakes harder to make. |
| **How it was proven** | 4 unit tests, failing before the fix and passing after. They use stand-in objects, not a running Qubes system. Not reproduced on the live Qubes lab. |
| **Hostile review** | Covered by the first review ([`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md)), which downgraded every item. |
| **Fix** | [`patches/qubes-core-admin-addon-whonix.patch`](../../patches/qubes-core-admin-addon-whonix.patch); the same 4 commits (identical `git patch-id`) are strict-`git am`-verified on `main` and `release4.3` as [`pass2-unified/qubes-core-admin-addon-whonix-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-addon-whonix-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-addon-whonix-r43.patch) (`pylint` 0 warnings, `pytest` 10/10 and 9/9). |

> **Corrected 12 Dec: upstream status per patch.** Which fixes on this page went upstream, which are in end-to-end tests, and why the others were not sent: [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

## Plain-English summary

A Whonix workstation qube is only anonymous while its network goes through a Whonix gateway. Qubes does not stop you from pointing it at `sys-firewall` instead. If you do, its traffic leaves with your real address. That is a user mistake, not a vulnerability, but it is an easy and costly one, so guard rails are worth having.

## What goes wrong

| What | Result of review |
|---|---|
| **dom0 lets you set a Whonix workstation's network qube to a non-Whonix qube**, or reset it to the system default. | Needs the trusted dom0 user to do it. No attacker path. Hardening. |
| **Opening a link or file from an anonymous qube in a disposable** can offer a non-anonymous disposable as the default choice. | Needs the default disposable template to have been changed in dom0, and the user to accept the prompt. LOW. |
| **Whonix tags are not applied when a feature is set by hand** with `qvm-features`. | Real, but only on that manual path, and only until `qubesd` restarts. LOW. |
| **A gateway that inherits its Whonix role from its template is not recognised** as a gateway, so new workstations use the default gateway instead. | Real. Traffic still goes through Tor either way. |
| **The Whonix gateway firewall "fails open".** | Downgraded. If the firewall fails to load, the gateway installs a drop-everything rule. It is open only if `nft` itself fails or the unit is masked. This part belongs to the Whonix project and has no patch here. |

## Am I affected?

In dom0, list every anonymous qube with its network qube:

```bash
qvm-ls --tags anon-vm --fields NAME,NETVM
```

Every line should show a Whonix gateway (by default `sys-whonix`) or `-` for no network. Anything else, such as `sys-firewall`, means that qube is not anonymous. Fix it with `qvm-prefs <qube> netvm sys-whonix`.

## Fix and how it was tested

[`patches/qubes-core-admin-addon-whonix.patch`](../../patches/qubes-core-admin-addon-whonix.patch) (commit `3bde673`, 3 files):

- Refuses to set or reset a Whonix workstation's network qube to something that is not a Whonix gateway.
- Restricts the disposable rule in `80-whonix.policy` to anonymous disposables.
- Applies the Whonix tags when the feature is set by hand.
- Recognises a gateway role inherited from the template.

Testing: 4 unit tests fail before and pass after. The first review ran them again and confirmed that, and also checked the policy change against the real policy engine. It noted that the tests call the handlers directly with stand-in objects, and that one of them only searches the policy text.

Open points from the review:

- Changing the system-wide default network qube is not guarded. A running workstation that uses the default would switch without a check.
- A side effect: a rule that names an anonymous disposable template explicitly changes from "deny" to "ask".

Original first-pass audit notes: [`audit/phase2/whonix-leaks.md`](../../audit/phase2/whonix-leaks.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 (`tirdad` kernel C module & `sclockadj.c`: `0` dynamic indirect calls) & Class A2 (Whonix Python/Bash/`yaml.safe_load`/`nf_tables`); `PC_CONTROLLED = 0` pre & post
- **What the proof shows:** In plain English: none of the Whonix or Kicksecure issues (`onion-grater`, `sdwdate`, `whonix-firewall`, `tirdad`, `replace-ips`, `qubes-core-admin-addon-whonix`) allows CPU instruction-pointer takeover or shell execution across a workstation→gateway boundary. `elf_cfg_check.py --assert-zero-indirect-calls` on Kbuild and userspace `tirdad.o` plus `sclockadj.o` proves **`0` dynamic indirect calls and `0` indirect jumps** (`livepatch` redirects via `ftrace` `RET` to immutable `.text`, matching the booted Clang kCFI `6.18.65` verification). `py_ast_boundary_check.py --assert-clean` across all 21 upstream Whonix Python files (`100%` `yaml.safe_load`, `0` `eval`/`exec`/`shell=True`) plus obscure-mechanism checks ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M10`/`M11`: `!!python/object/apply` `ConstructorError` and `replace-ips` `O_DIRECTORY | O_NOFOLLOW` / `O_NONBLOCK` `.bashrc` & `/proc/self/mem` symlink/FIFO rejection) confirm `PC_CONTROLLED = 0` and `0` command executions pre & post.
- **Proof artifacts & recorded trace:** [`lane-16-whonix-kicksecure.md`](../../verification/pc-control-proofs/proofs/lane-16-whonix-kicksecure.md) (JSON verdict: [`lane-16-whonix-kicksecure.json`](../../verification/pc-control-proofs/verdicts/lane-16-whonix-kicksecure.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-16-whonix-kicksecure/tests/run_test.py
  ```

