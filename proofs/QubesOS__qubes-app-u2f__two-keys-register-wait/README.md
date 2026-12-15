# CTAP proxy 2.0.8: with two keys attached, a registration waits for the slower key

The proxy sends each request to every security key that is attached to the USB qube. With two keys, the service in the USB qube writes the first answer at once. But it exits only when the second key has finished too, and the client waits for that exit. In the test the second key answered after six seconds, and the registration from the client qube took 6.23 seconds, although the first key had answered at the start. The second key also created a credential, which was thrown away: the caller never got it, and no policy file has it.

This is a reliability bug with low priority, not a security issue. It was found by the [CTAP and U2F proxy audit](../../docs/audits/exp-u44-2026-12-14.md) and seen in both of its passes on 14 December 2026.

## Observed

Two software keys are attached to `usb-qube`. The first answers at once, the second after a delay of six seconds. `work-a` sends one CTAP2 register request.

| | First pass | Second pass |
|---|---|---|
| Time until the call from `work-a` returned | 6.23 s | 6.23 s |
| First key created its credential | 0.002 s after its info request | 0.002 s |
| Second key created a credential too | 6.0 s later | 6.0 s later |
| Credential of the first key in the policy file | not recorded | yes |
| Credential of the second key in the policy file | not recorded | no |

From the second pass:

```text
F04_TWO_TOKENS_REGISTER rc=0 st=0x0 cred_hash=dc419933d0743f1a0f189db5ff5b053f dt=6.23s
[...]
{"ts": 1797250491.266, "token": "VER Fast", "event": "ctap2_mc_ok", "pin_set": false, "pin_retries": 8, "boot_retries": 3, "rp_id": "two.test", "rk": false, "uv": false, "cred_hash": "dc419933d0743f1a0f189db5ff5b053f", "rp_has_name": true}
[...]
{"ts": 1797250497.268, "token": "VER Slow", "event": "ctap2_mc_ok", "pin_set": false, "pin_retries": 8, "boot_retries": 3, "rp_id": "two.test", "rk": false, "uv": false, "cred_hash": "add0cda88f6bcd94a999ef877986af26", "rp_has_name": true}
```

After the run the policy file had a line for `dc419933...` and none for `add0cda8...`.

Logs: [first pass](logs/first-pass/test5cd_oversized_and_twotokens.log), section 5d-i, and [second pass](logs/second-pass/05_finding04_live.log).

## Cause, read from the source

In [`mux.py` at `c3e581b`](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/sys_usb/mux.py#L94-L134) the service starts one thread per key. When one key answers, it cancels the tasks of the others and writes the answer. Canceling such a task doesn't stop its thread, and the code gives python-fido2 nothing with which it could send a cancel to the key. The process then waits for the remaining threads before it exits, and the client proxy waits for the process.

The source shows that the service sends no cancel. The run could not show it: the software key sleeps for its delay and reads nothing in that time, so it would have ignored a cancel as well.

## What a hardware key would change

Neither run used a hardware key. The software key approves every request by itself after its delay, and a hardware key normally waits for a touch. So with two hardware keys the wait should last until the second key is touched or gives up, and the second key should create a credential only if it is touched as well. The runs don't show this.

The credentials in the test were not discoverable (`"rk": false`). For such a credential a hardware key normally stores nothing on the key. The runs show neither what a physical key keeps nor whether a discoverable credential stays on the second key.

## A note for a fix

Read from the source: the service waits for the keys in rounds of five seconds, and keeps waiting after a round without an answer. That is needed: a touch can take longer than five seconds, and [advisory 50](../../advisories/02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md) records an earlier patch of this tracker that gave up after the first round and lost such touches. A fix should cancel the other keys once one has answered, and leave the rounds alone.

Also read from the source and not run: the loop that collects the answers handles a canceled task. Any other exception from the thread of one key ends the whole request.

No change was written or tested for this finding.

## Upstream state

On 14 December 2026 the audit read the titles of the 41 issues with the label `C: CTAP/U2F proxy` and of the 29 pull requests of the repository. None of them describes this. The closest, [QubesOS/qubes-issues#8950](https://github.com/QubesOS/qubes-issues/issues/8950), is about registering a second key after the first and was closed as not planned.

It stays in this tracker. It was found by code analysis, and the audit found no user report of it.

## Setup

As in the [access control proof](../QubesOS__qubes-app-u2f__access-control-and-key-handle-scoping/README.md): bare-metal Qubes OS 4.3.2, Xen 4.19.6, Fedora 44 qubes with `qubes-ctap-2.0.8-1.fc44` and `python3-fido2-2.2.1-1.fc44`. KSM was off, so the timing was not affected by page merging on the test machine.

## How to reproduce

Set up the qubes as in the access control proof. The scripts are in [its `scripts/` folder](../QubesOS__qubes-app-u2f__access-control-and-key-handle-scoping/scripts/).

1. In the USB qube, as root, start two keys, each in its own terminal:

   ```sh
   python3 swtoken.py --name Key1 --serial KEY1 --log /tmp/key1.jsonl --state /tmp/key1.json
   python3 swtoken.py --name Key2 --serial KEY2 --delay 6 --log /tmp/key2.jsonl --state /tmp/key2.json
   ```

2. In `work-a`, send one CTAP2 register request to `u2f.Register` and measure how long the call takes.
3. Read both key logs in the USB qube, and `/etc/qubes/policy.d/60-registered-arguments.policy` in dom0.

Expected: the call takes about as long as the delay of the second key, both logs have a `ctap2_mc_ok` line, and the policy file has the credential of the first key only.

Neither pass kept the script that sent and timed the request in step 2. `time python3 t4_clientpin.py victim_register_no_pin` sends the same kind of request with a kept script. The test did not run it in this form.

## Not tested

- Hardware keys, a browser, and more than two keys.
- U2F registration with two keys.
- Debian and Whonix templates.

## Names in the logs

As in the access control proof: role names for the qubes, `<lab-host>` for the host, and `Test` at the start of the key labels of the first pass. Nothing else was changed.

## Files

- `logs/first-pass/test5cd_oversized_and_twotokens.log`: the two-key run, in section 5d-i. Section 5c is a memory sampler that failed. Sections 5d-ii and 5d-iii are a check for [QubesOS/qubes-issues#11302](https://github.com/QubesOS/qubes-issues/issues/11302) and a sign-in with two listed credentials. The [audit notes](../../docs/audits/exp-u44-2026-12-14.md) say what those two show.
- `logs/second-pass/05_finding04_live.log`: the second pass, with the policy file after the run.

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5.

Written with AI assistance.
