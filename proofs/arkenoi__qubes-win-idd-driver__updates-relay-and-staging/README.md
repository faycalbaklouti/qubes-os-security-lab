# Proof: the QWT-NG updates relay lets three URL forms past its host allowlist

The updates relay in QWT-NG 4.3.49 let three requests for a host outside its allowlist pass the allowlist. For each one it tried to open an update-proxy channel, as it does for an allowed Windows Update request. No channel connected in this setup, so nothing was forwarded. In each URL the allowlisted name sits where the relay parser looks for it but where HTTP doesn't use it:

- `http://windowsupdate.com:80@evil.invalid/exfil` (the name in the user-info part)
- `http://evil.invalid?.windowsupdate.com` (after a `?` with no slash)
- `http://evil.invalid#.windowsupdate.com` (after a `#` with no slash)

A relay built from a prototype patch denied all three immediately. Running the stock relay again showed the bypass again. This is a bug in the QWT-NG allowlist, not a Qubes OS security issue: the requests go through `qubes.UpdatesProxy`, which already lets Linux templates reach any host. The classification is on the [audit notes page](../../docs/audits/exp-u33-2026-12-14.md).

## Setup

The Windows qube ran the QWT-NG 4.3.49 release (tag `v4.3.49-agent4d1cd03`, commit `4e65cd724ae6`). The audit read the source and wrote the prototype patch at `ad7da1c68d90`, a later commit on `main`. The relay source is the same at the release, at that commit, and at `f30bc100`, a commit from 14:33 UTC on 14 December 2026. The `qwt-ng` dom0 helper isn't part of the release: it was added on 11 December 2026. Its `guest_run_ps` function is the same at the two later commits. The [audit notes page](../../docs/audits/exp-u33-2026-12-14.md#what-was-audited) says what changed in the relay and the helper after `f30bc100`.

The test ran on the host of the earlier run in the [`xenvbd` proof](../xenproject__xenvbd__live-sector-size-memory-leak/README.md), a bare-metal Qubes OS 4.3.2 system. This log doesn't record the dom0 state. The PV driver run on the same host 17 minutes later recorded Xen 4.19.6, `qubes-core-dom0-4.3.53-1.fc41` and KSM off, and KSM can't affect this test anyway. The Windows qube ran Windows 11 build 26300.9457. The log prints `Windows 10 Enterprise Evaluation`, the product name that Windows 11 keeps in the registry.

```text
stock relay: C:\Program Files\Qubes Tools\bin\qubes-updates-relay.exe
  SHA-256 f13ebc24da702681776592747dfcc7be4326ae0d912e65ad5a9012a13ca83f4f
fixed relay: built in the qube from the patched guest/qubes-updates-relay.cs
             with the in-box .NET 4 compiler
  SHA-256 af264c9bddb8a4711f3173979c089884e1c40f99f7f5a414ef8d992c9340f667
```

## How the test works

[`qwtng_audit.ps1`](qwtng_audit.ps1) ran as SYSTEM in the Windows qube. It registered itself as an update caller and started three relays in turn, each on its own local port: the stock binary, the fixed binary, and the stock binary again. It sent the same six requests to each relay, one at a time, and waited up to 10 seconds for each answer.

A relay that refuses a request logs `DENY` and answers 403 right away. A request that passes the allowlist waits for an update-proxy channel instead. In this setup none connected, so after 20 seconds the relay logged `CHAN ... relay never connected back` and closed the request. By then the script had stopped waiting and moved on, so a `CHAN` line shows up later in the log than its request. The `CLOSE` line right after it names the request. The script stopped each relay right after the 10-second wait for its last request, so that request never got a `CHAN` line.

To repeat the stock runs, copy the script into a throwaway Windows qube with QWT-NG 4.3.49 and run it as SYSTEM:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File qwtng_audit.ps1
```

The `-PatchedRelayCs` option needs the prototype patch, which this folder doesn't include. In a fresh qube without an earlier build, the compile step then fails and the script skips the fixed relay. It still runs both stock relay passes and the staging folder check. The script overwrites and then deletes the `UpdaterPids` value under `HKLM\SOFTWARE\Qubes\UpdatesProxy`. It also leaves the folder `C:\u33-qwtng` behind.

## Results

| Request, in the order sent | Stock relay | Fixed relay | Stock relay again |
|---|---|---|---|
| plain request to `evil.invalid` | denied | denied | denied |
| user-info form | passed the allowlist | denied (`host=(unparsed)`) | passed |
| `?` form | passed | denied | passed |
| `#` form | passed | denied | passed |
| an allowed `GET`, then a pipelined `GET` for `evil.invalid` | the allowed `GET` passed, nothing logged for the second | not denied within 10 seconds | the allowed `GET` passed, nothing logged for the second |
| allowlisted Windows Update URL | not denied within 10 seconds | not denied within 10 seconds | not denied within 10 seconds |

"Passed" means that the relay log shows the channel attempt for that request. In the fixed run, only the last two requests weren't denied, and the script stopped the relay before either of them logged a `CHAN` line.

These are the relay log lines for the user-info form with the stock and the fixed binary, from [`qwtng-3-arms-live.log`](qwtng-3-arms-live.log):

```text
[20261214.122539.331-7228:7856-W] CHAN token=c55b560bd75f4195b278aeb0a3ddd54e relay never connected back
[20261214.122539.342-7228:7512-E] CLOSE reason=no-channel peer=powershell (pid 8860) - 403 to client req=[GET http://windowsupdate.com:80@evil.invalid/exfil HTTP/1.1]
[20261214.122612.066-8780:5564-I] DENY host=(unparsed) req=[GET http://windowsupdate.com:80@evil.invalid/exfil HTTP/1.1]
```

## Must keep working

- The fixed relay passed all 18 checks of its built-in self-test, including a 20 MiB response, chunked and close-delimited bodies, `HEAD` and `204` handling, and caller identification under process churn.
- The fixed relay didn't deny the allowlisted Windows Update URL within the 10-second wait, the same as the stock relay.

## Not tested

- Request pipelining. The relay forwards everything it read from the client, so the code suggests a second request could pass behind an allowed `GET`. No channel connected, so nothing was forwarded, and this part comes from reading the code only.
- The `guest_run_ps` race in the `qwt-ng` dom0 helper, which checks the hash of a script in a user-writable folder and then runs it from there. The [audit notes page](../../docs/audits/exp-u33-2026-12-14.md) says when the script runs as SYSTEM. The race was never run. The log only shows that the proposed staging folder gets the intended access list (`STAGE_ACL=NT AUTHORITY\SYSTEM:FullControl:Allow; BUILTIN\Administrators:FullControl:Allow`, `STAGE_OUT=STAGED_OK`).
- A caller that isn't registered. The script registered itself as an update caller and sent the request lines directly. No run shows that Windows Update, Delivery Optimization or BITS can be made to send these request lines.
- A real template update. The relay is meant for Windows templates, and the test drove it directly in a standalone Windows qube.

This folder doesn't include the prototype patches behind the fixed relay and the staging folder. They need a rewrite and review before anyone should apply them.

Models used: finding, live test and prototype fixes by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5.
