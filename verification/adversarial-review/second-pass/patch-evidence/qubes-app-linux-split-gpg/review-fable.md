# Review: split-gpg trust-option series (fix/security-hardening)

Read-only review. I changed nothing in the repository.

- **The branch changed while I was reviewing.** I was asked to review `2418209` and `e6beabf`. At 21:52:15 (branch reflog) they were replaced by `5c68781` and `6b15a63`, with the same subjects. `e6beabf` is kept as `refs/backup/split-gpg-e6beabf`. I did not do this: I only ran read-only git commands there.
- Sections (a) to (e) are about the commits I was asked to review. The section "The rewritten commits" says what still applies to the new ones. I re-ran the tests and my own checks on them.
- Commits: `2418209` "Disallow --trusted-key", `e6beabf` "Allow only always, direct and auto as --trust-model", on top of `fc30cff` (v2.0.88).
- GnuPG source cited as `file:line` is 2.4.9 (`g10/`), unless a version is named. Installed GnuPG on the host: 2.4.4 (Ubuntu 2.4.4-2ubuntu17.6).
- Everything marked "run" below was run by me on the host with gpg 2.4.4, in temporary GNUPGHOMEs. The commands and the output are in the appendix.

## Result in short

### The commits I was asked to review (`2418209`, `e6beabf`)

The C change is correct. I found no way for a client to get around it, and the tests fail before the fix and pass after it (I re-ran them).

Changes are still needed, because of these five points. None of them is a bug in the C code.

1. **Commit 1 breaks sops, and does not say so.** Upstream allowed `--trusted-key` on purpose, for sops (commit `d1b3dff`, 2020). sops still passes it on every encryption. After commit 1 that fails. (Run, see section d.)
2. **Commit 1, "The entry stays after the request", is wrong for the GnuPG version the logs were made with.** gpg 2.4.4 resets the owner trust entry on the very next request. What stays is the stored validity of the key, and that is enough for later requests to report TRUST_ULTIMATE. (Run, see section a.)
3. **Commit 2, message and code comment: the tofu sentence is incomplete and one sentence is too strong.** tofu and tofu+pgp also switch a classic backend to pgp, and tofu can wipe stored validity. "always, direct and auto only change how the current request computes validity" is not exactly true for direct and auto. (Run, see section a.)
4. **Two tests do not test what their name says, and one test cannot show what the message claims.** `test_012` and `test_025` still pass when gpg-client rejects nothing. `test_030` would also pass for pgp. (Run, see section c.)
5. **Commit 2 breaks an upstream integration test.** `test_080_option_parser` in `tests/splitgpg/tests.py` gets a message it does not know and fails. (Client output run; the test itself needs Qubes and was not run. See section d.) The first version of this report said the integration tests were not affected. That was wrong: I had only searched the tree for the option names, and this test asks gpg for its options at run time. The other review (`review-gemini.md`) found it.

### The rewritten commits (`5c68781`, `6b15a63`)

Point 5 is fixed. So are the first half of point 4 and the too-strong sentence of point 3. The code now also accepts capital spellings of the three allowed names; I checked that this is safe.

Still open:

1. sops is still broken, and the message still does not say so (run).
2. Commit 1 still says "the entry stays after the request". It also lost a condition: the sentence is not true for a backend whose gpg.conf sets `trust-model always` or `direct` (run).
3. Commit 2 and the code comment still say only that tofu and tofu+pgp "create tofu.db".
4. Commit 2: one sentence about a backend without trustdb.gpg contradicts the paragraph above it.
5. `test_030` still cannot tell the allowed models from pgp or tofu.

Details and suggested texts are in the section "The rewritten commits". The verdict at the end holds for both versions.

Smaller points are listed at the end of each section.

Not done: I did not run any GnuPG newer than 2.4.4 (statements about 2.4.5 to 2.4.9 are from source only). I did not run the Qubes integration tests in `tests/splitgpg/`. I did not run sops itself, only the exact gpg command line that sops builds.

---

## (a) The commit messages and the code comment, sentence by sentence

### Commit 1 (`2418209`)

| # | Sentence | Verdict | Support / problem |
|---|---|---|---|
| 1 | "With the default trust model (auto, which uses the pgp model stored in a new trustdb.gpg), GnuPG writes every key given with --trusted-key into the backend's trustdb.gpg with ultimate owner trust." | Correct, one condition missing | Default is auto: `gpg.c:2502`. A new trustdb stores pgp: `tdbio.c:606-609`. auto reads it: `trustdb.c:640-644`. `--trusted-key` is registered at `gpg.c:3576` and written by `verify_own_keys()` at `trustdb.c:449-466`, which runs only for pgp, classic, tofu and tofu+pgp (`trustdb.c:663-669`). Run: the record appears as `ot=6 ... f=01`. Missing condition: the request must use the trustdb. With `--version`, `--list-config` or `--export-ownertrust` nothing is written (`gpg.c:4349-4376`; run). |
| 2 | "The entry stays after the request:" | **Wrong for gpg 2.4.4** (and for 2.2.40 by source) | gpg 2.4.4 resets the entry on the next request that does not list the key: `trustdb.c:381-397` in 2.4.4 (same code at `trustdb.c:338-351` in 2.2.40). Run: `ot=6 f=01` becomes `ot=0 f=00` after the first later request. Since 2.4.5 the reset only happens when the later request has a trusted-key option of its own (`trustdb.c:420-421`, variable `any_trusted_key_seen`), so there the entry does stay. Source only, not run. |
| 3 | "later requests from any client of the same backend that do not pass --trusted-key get TRUST_ULTIMATE for signatures made with that key." | Correct | Run on 2.4.4: three later `--verify` requests all report TRUST_ULTIMATE, and `-k` shows validity `u`. The reason on 2.4.4 is the validity record (`v=6`) that the first request stored; it is read at `trustdb.c:1402-1447`. It lasts until the trustdb is rebuilt: after `gpg --yes --check-trustdb` the result is TRUST_UNDEFINED again (run). "any client": gpg-server never uses the client name (`src/gpg-server.c:31-36`, `argv[2]` is not read again) and `qubes.Gpg.service` starts the same gpg for every client. The two client names in the test are only labels. |
| 4 | "This needs the key's public key in the backend's keyring." | Correct | `trustdb.c:456-459`. Run: "no public key for trusted key - skipped", no effect. |
| 5 | "Remove --trusted-key from the allowed options, so that gpg-client and gpg-server reject it with "Forbidden option: --trusted-key"." | Correct | `src/gpg-common.h` diff; check at `src/gpg-common.c:373-387`. Logs 11, 21, 22 and my runs. |
| 6 | "Add src/test_trust_options.py, run by "make -C src check"." | Correct | |
| 7 | "It starts gpg-server with real GnuPG ... sends --trusted-key both through gpg-client and straight to gpg-server ... and checks that a later --verify of a third-party signature still reports TRUST_UNDEFINED." | Correct | Matches the test. Note for (c): the through-gpg-client case does not show that gpg-client itself rejects. |
| - | (missing) | **Missing** | The message does not say that this breaks sops. See (d). |

Corrected wording for sentences 1 to 4:

> With the default trust model (auto, which uses the pgp model stored in a new trustdb.gpg), a request that uses the trustdb (for example -k or --verify) makes GnuPG write every key given with --trusted-key into the backend's trustdb.gpg as ultimately trusted, and store ultimate validity for its user IDs. This needs the key's public key in the backend's keyring.
>
> That outlasts the request: later requests from any client of the same backend that do not pass --trusted-key get TRUST_ULTIMATE for signatures made with that key. GnuPG 2.4.5 and later keep the owner trust entry. Older versions (tested: 2.4.4) reset the entry on the next request but leave the stored validity, so the result is the same until the trustdb is rebuilt.

### Commit 2 (`e6beabf`)

| # | Sentence | Verdict | Support / problem |
|---|---|---|---|
| 1 | "A trust model chosen with --trust-model can change state in the backend that later requests use:" | Correct for pgp and classic. Too strong for the tofu line as written | A default backend never opens tofu.db in later requests: it is only used under a TOFU model (`trustdb.c:1286-1287`, `pkclist.c:1364`, `keylist.c:1950-1951`). With the corrected tofu line below, this sentence becomes true for tofu too. |
| 2 | "pgp and classic: if the model differs from the one stored in the backend's trustdb.gpg (pgp in a new trustdb), GnuPG checks the trustdb and stores the requested model." | Correct, two conditions missing | Marked as needed: `trustdb.c:663-672`. Run: `trustdb.c:1201-1223`. Stored: `trustdb.c:2460`, `tdbio.c:554-577`. Missing: (i) only in a request that lists keys or checks a signature (`keylist.c:192`, `keylist.c:216`, `trustdb.c:1276`). Run: `-k`, `-K`, `--fingerprint`, `--list-sigs`, `--verify` switch the model; `--version`, `--list-config`, `--export`, `--export-ownertrust` do not. (ii) not when no-auto-check-trustdb is set (`trustdb.c:1212-1217`; run, both as client option and in the backend's gpg.conf). |
| 3 | "Later requests without --trust-model use auto, the default when the backend's gpg.conf does not set trust-model, and auto takes the stored model." | Correct | `gpg.c:2502`, `trustdb.c:640-644`. Run: "using classic trust model". |
| 4 | "So one request with classic switches a default backend to the classic model, and one with pgp switches a backend whose owner chose classic to pgp." | Correct | Log 20 (tests 020, 022) and my runs. Note: this holds when the owner chose classic with a one-off command. If the owner chose it in gpg.conf, the owner's next request switches back (run). That is consistent with sentence 3. |
| 5 | "tofu and tofu+pgp: GnuPG creates tofu.db in the backend's GNUPGHOME." | **Incomplete**, and one condition missing | True for the tested request (`tofu.c:942-952`, log 20). Missing: (i) only when the request works out the validity of a key that is in the keyring. Run: not for `--version`, `--list-config`, `--export`, `-k` with no match, or an empty keyring. (ii) GnuPG treats tofu and tofu+pgp as pgp for the stored model (`tdbio.c:560-563`, `tdbio.c:877-883`), so they **also switch a classic backend to pgp**. Run. (iii) When `tofu` runs the trustdb check, GnuPG resets all stored validity and puts back only the ultimately trusted keys (`trustdb.c:2227`, `trustdb.c:2277-2280`, `trustdb.c:2446-2469`). Run: a key that was TRUST_FULLY because the owner certified it becomes TRUST_UNDEFINED for later requests, until the trustdb is rebuilt. This also happens in a default (pgp) backend when a check is due. (iv) The file may already exist: GnuPG creates it on any key update, under any model (`keydb.c:1422`; source only). The request then adds rows (run: one binding and one signature row after a tofu `--verify`). |
| 6 | "always, direct and auto stay allowed, because they only change how the current request computes validity:" | **Too strong** | Run: `direct` and `auto` create trustdb.gpg when it is missing (`gpg.c:4375`, `trustdb.c:622-625`). That differs from the backend's own behaviour only when its gpg.conf says `trust-model always`. Run: `auto` runs a trustdb check that is due and rewrites trustdb.gpg, like a request without the option. In neither case can the client choose what is stored. |
| 7 | "auto takes the model stored in trustdb.gpg, so it cannot change it" | Correct | `trustdb.c:640-644`. Run: stored classic stays classic. One exception, same as without the option: an unknown stored value is replaced by pgp (`trustdb.c:647-656`; source only). |
| 8 | "and with always and direct GnuPG does not run the trustdb check that stores the model (init_trustdb() and check_trustdb_stale() in GnuPG's g10/trustdb.c run it only for pgp, classic, tofu and tofu+pgp)." | Correct in substance, names inexact | Run: with stored classic, and with a check due, always and direct leave trustdb.gpg byte-identical. But `init_trustdb()` does not run the check, it only marks it as needed (`trustdb.c:671-672`). The function in `g10/trustdb.c` is `tdb_check_trustdb_stale()` (`trustdb.c:1191`); `check_trustdb_stale()` is its wrapper in `g10/trust.c:300-308`. |
| 9 | "--always-trust, which is the same as "--trust-model always", is unchanged." | Correct | `gpg.c:3030` and `gpg.c:2196-2197` set the same value. Still allowed (`src/gpg-common.h:142`). Run. |
| 10 | "Reject every other value with "Forbidden --trust-model value: ..."." | Correct | `src/gpg-common.c:434-443`. Run. |
| 11 | "GnuPG accepts model names in any case; the comparison here is exact, so "CLASSIC" is rejected as well." | Correct, one consequence missing | `gpg.c:2192-2207`. Missing: "Always", "ALWAYS", "AUTO" and "Direct" are rejected too, although GnuPG accepts them and they are harmless. |
| 12 | "Extend src/test_trust_options.py: ... for always, direct and auto, --verify still works and leaves trustdb.gpg unchanged." | Correct as a description of the test | But "leaves trustdb.gpg unchanged" is only true because the test backend has no check due. See (c). |

Corrected wording for sentences 5, 6 and 8:

> - tofu and tofu+pgp: GnuPG stores them as pgp, so they switch a classic backend to pgp in the same way. When tofu runs the trustdb check, GnuPG keeps only ultimately trusted keys valid: keys that were valid because the owner certified them lose their stored validity until the next check. Both models also record the keys they see in tofu.db in the backend's GNUPGHOME, and create that file if it is missing.
>
> always, direct and auto stay allowed, because with them the client cannot choose what GnuPG stores: auto takes the model stored in trustdb.gpg, so it cannot change it, and with always and direct GnuPG does not run the trustdb check that stores the model (in GnuPG's g10/trustdb.c, init_trustdb() marks the check as needed and tdb_check_trustdb_stale() runs it, both only for pgp, classic, tofu and tofu+pgp). auto still runs a check that is due, as a request without --trust-model does, and direct and auto create a missing trustdb.gpg.

And add to sentence 2: "This happens in a request that lists keys or checks a signature, such as -k or --verify."
And to sentence 11: "... so "CLASSIC" is rejected, and so are "Always" and "AUTO"."

### The new comment in `src/gpg-common.c:435-439`

> "Allow only models that leave the backend's trust state alone: "auto" uses the model stored in trustdb.gpg, and with "always" and "direct" GnuPG skips the trustdb check that stores the model. pgp and classic can change the stored model, and tofu and tofu+pgp create tofu.db."

- "leave the backend's trust state alone": too strong, for the reasons under sentence 6.
- "tofu and tofu+pgp create tofu.db": incomplete, for the reasons under sentence 5.

Suggested comment:

```c
            // Allow only models with which the client cannot choose what
            // GnuPG stores in the backend: "auto" uses the model stored
            // in trustdb.gpg, and with "always" and "direct" GnuPG never
            // runs the trustdb check that stores the model.  pgp,
            // classic, tofu and tofu+pgp can change the stored model
            // (tofu is stored as pgp), and tofu and tofu+pgp also write
            // to tofu.db.
```

### What each model can change (the focus question)

| Model | Change the stored model | Run the trustdb check, rewrite stored validity | Create trustdb.gpg | tofu.db |
|---|---|---|---|---|
| pgp | Yes, if stored is classic (run) | Yes | Yes | No |
| classic | Yes, if stored is pgp (run) | Yes | Yes, stores classic | No |
| tofu | Yes, classic becomes pgp (run) | Yes, and it wipes validity that came from certifications (run) | Yes | Yes, when a key's validity is worked out (run) |
| tofu+pgp | Yes, classic becomes pgp (run) | Yes | Yes | Yes (run) |
| **always** | **No** (run) | **No**, even when a check is due (run) | **No** (run; `gpg.c:4375`) | No (run) |
| **direct** | **No** (run) | **No**, even when a check is due (run) | Yes, stores pgp (run; `tdbio.c:606-609`) | No (run) |
| **auto** | **No**, it uses the stored one (run) | Yes, under the stored model, same as without the option (run) | Yes (run) | No (run). Only if the stored model itself were tofu, which GnuPG never stores (`tdbio.c:560-563`, `tdbio.c:595-598`); source only |

Entries without "(run)" are from the source only.

So the claim that matters holds: with always, direct and auto a client cannot change the stored model, cannot add an ultimately trusted key, and cannot make GnuPG write tofu.db. The allow-list is sound. Only the wording around it needs fixing.

Upstream agrees with the general claim. The GPGME manual says about its "trust-model" flag: "In some versions of GnuPG setting the trust-model changes the default trust-model for future operations. A change in the trust-model also can have unintended side effects, like rebuilding the trust-db." (gpgme `doc/gpgme.texi:3256-3260`).

---

## (b) Can a client still reach the same stored change through another allowed option?

No. I found no way.

- **Trust model.** In GnuPG the model is set in only three places: the default (`gpg.c:2502`), `--always-trust` (`gpg.c:3030`) and `--trust-model` (`gpg.c:2190-2210`). No compliance option (`--openpgp`, `--rfc2440`, `--rfc4880`, `--pgp6/7/8`, `--gnupg`) touches it. `--marginals-needed` and the other options that go into the version record are not in split-gpg's table, so getopt rejects them.
- **Ultimately trusted key.** Owner trust is written only by `--trusted-key` (`trustdb.c:462`), key generation (`keygen.c:6123`), key editing (`keyedit.c`, `pkclist.c:398`) and `--import-ownertrust` (`tdbdump.c:126`). None of the other three is in the table. `--default-key`, `-u`, `-r`, `--encrypt-to`, `--sender` and `--try-secret-key` only pick keys for the current request (I checked all uses of `opt.def_secret_key`: `getkey.c`, `pkclist.c:1015`, `skclist.c:392`).
- **tofu.db.** It is opened only under a TOFU model, by `--tofu-policy` (not in the table), or on a key update (`keydb.c:1422`), which no allowed command does.
- **Parser tricks (run against the patched gpg-server).**
  - An option-like word after an option that needs an argument is used as that argument by GnuPG as well. `--comment --trusted-key=FPR -k`, `--sender --trust-model=classic -k`, `-u --trust-model=classic -k` and eight more: stored state unchanged in every case.
  - Abbreviations are rejected: `--trust-mode classic`, `--trusted FPR`.
  - `--trust-model=Classic`, `--trust-model=` (empty), `"--trust-model=classic "` (space at the end), a second `--trust-model pgp` after `--trust-model always`, and `--always-trust --trust-model=tofu` are all rejected.
  - `-k -- --trust-model classic` is passed on, and GnuPG treats the words as key names ("'--trust-model' is not considered an option").
- **What a client can still cause.** A request without any trust option already makes GnuPG run a trustdb check that is due, and create a missing trustdb.gpg. That is GnuPG's own housekeeping, under the stored model and from the owner's own data. The client cannot choose the result. `auto` in a backend whose gpg.conf says `trust-model always` or `direct` makes that housekeeping run where the backend's own requests would skip it (see sentence 6). I see no harm in it.

One fact that is useful for a workaround text, not a defect: on gpg 2.4.4 `gpg --export-ownertrust` does **not** show an entry made with `--trusted-key` (`tdbdump.c:112-115` skips them). To see the effect use `gpg --list-trustdb`; to remove it use `gpg --yes --check-trustdb` (run).

---

## (c) The tests

Re-run by me, with fresh builds from `git archive`:

| Code | Test file | Result |
|---|---|---|
| v2.0.88 (`fc30cff`) | from `e6beabf` | 9 of 11 fail (010, 011, 012, 020, 021, 022, 023, 024, 025) |
| `2418209` | its own | 4 of 4 pass |
| `2418209` | from `e6beabf` | 6 of 11 fail (020 to 025) |
| `e6beabf` | its own | 11 of 11 pass |
| `e6beabf`, built with `-fsanitize=address,undefined -Werror` | its own | 11 of 11 pass, no sanitizer report |

This matches logs 20, 21 and 22. On the unpatched code each failing test shows the stated reason in its output, not only a different exit status: TRUST_ULTIMATE (010 to 012), "classic" (020, 021, 025), "pgp" (022), "tofu.db created" (023, 024).

The tests are steady: 320 runs (32 at a time, 10 rounds) had 0 failures. No agent, no socket directory and no temporary directory was left behind.

I also changed the patched code in five ways to see whether the tests notice:

| Change to the patched code | Noticed? |
|---|---|
| `--trusted-key` allowed again | Yes: 010, 011, 012 fail |
| Deny-list of the four exact names instead of an allow-list | Yes: 021 fails |
| Check only in gpg-client | Yes: 020 to 024 fail |
| Allow `classic` too | Yes: 020, 025 fail |
| Allow only `always` | Yes: 030 fails |
| **Check only in gpg-server (gpg-client forwards everything)** | **No: all 11 pass** |

Problems:

1. **`test_012_trusted_key_via_client` and `test_025_trust_model_via_client` do not test what they say.** Their docstrings say "gpg-client rejects ... before contacting the backend" and "gpg-client rejects ... as well". But the stub passes gpg-server's error text and exit status through, so both tests pass when gpg-client rejects nothing (last row above). Today that cannot go wrong, because both programs share `parse_options()`. Fix: let the stub leave a marker file when it is called, and assert that the marker is absent. Or rename the tests to what they do check ("is rejected when sent through gpg-client").
2. **`test_030_allowed_trust_models` cannot show what the commit message claims.** Its "trustdb.gpg unchanged" check holds in the test backend for pgp, tofu and tofu+pgp as well (run: only classic changes the file there), because the stored model is already pgp and no check is due. So it does not show that always, direct and auto are safer than the rejected models. And for auto it is true only in that state: with a check due, auto rewrites trustdb.gpg (run). Suggested: run the three models against a backend whose stored model is classic (as `test_022` prepares it) and assert that the stored model is still classic and no tofu.db exists; and for always and direct, make a check due first (`gpg --no-auto-check-trustdb --import-ownertrust` with one line `FPR:4:`) and assert that trustdb.gpg is unchanged. I ran exactly these cases by hand and they hold.
3. Small: `stop_gpg_agent()` calls `os.rmdir()` on the socket directory right after `gpgconf --kill all`. gpgconf only waits for gpg-connect-agent (`tools/gpgconf-comp.c:762-769`); the agent removes its sockets after it has answered (`agent/command.c:3837-3839`, then `agent/command.c:4493`). So the order is not guaranteed. I could not make it fail: 0 of 200 direct tries and 0 of 320 test runs. Making the rmdir best-effort would remove the doubt.

`test_000` and `test_030` pass on all three trees. That is as intended: they check that the setup works and that the allowed models still work.

---

## (d) Regressions: legitimate use that the change breaks

1. **sops encryption through Split GPG (commit 1). Not mentioned in the commit message.**
   - Upstream allowed `--trusted-key` for exactly this: commit `d1b3dff` (2020-01-22), "Whitelist opts to get mozilla/sops compatibility ... `--trusted-key <LONG ID>`" (https://github.com/QubesOS/qubes-app-linux-split-gpg/commit/d1b3dff05187cb2b895d4103079f6070717df1a1). The lab clone is shallow, so the commit is not in it.
   - sops still does it: `pgp/keysource.go:341-353` on main builds `--no-default-recipient --yes --encrypt -a -r FPR --trusted-key SHORTID --no-encrypt-to` (https://github.com/getsops/sops/blob/main/pgp/keysource.go).
   - Run with that exact command line through `gpg-client-wrapper`, gpg-client and gpg-server:
     - v2.0.88: exit 0, a PGP message comes back. It also leaves the recipient key ultimately trusted in the backend (`ot=6 ... f=01`), and a later request without `--trusted-key` encrypts to it as well. So this is the very behaviour commit 1 removes.
     - `e6beabf`: exit 1, "Forbidden option: --trusted-key".
   - The arguments are a fixed list in that function; I found no setting to leave the option out. The same request with `--always-trust` in place of `--trusted-key SHORTID` works on the patched code and stores nothing (run).
   - Needed: say this in the commit message. Options for the code:
     - A. Message only. sops users need their own `SOPS_GPG_EXEC` script that drops `--trusted-key KEY` and adds `--always-trust`.
     - B. A third commit that makes `gpg-client-wrapper` do that translation. sops must use the wrapper anyway, because gpg-client does not know `--yes`. This keeps sops working with nothing stored. The cost: for other callers of the wrapper, `--trusted-key KEY` then means "trust every key in this one request". A client can already ask for that with `--always-trust`, so it gives no new power.
     - I recommend B, as its own commit. A is the minimum.
2. **`--trust-model pgp`, `classic`, `tofu`, `tofu+pgp` are now rejected (commit 2).** Intended. I know of no common tool that passes them. But applications built on GPGME can: its "trust-model" context flag is passed on as `--trust-model=VALUE` (gpgme `src/engine-gpg.c:792-797`; the manual's own example is "tofu+pgp"). Such an application now fails through Split GPG. Worth one sentence in the message.
3. **Capital spellings of the allowed values are rejected (commit 2).** `--trust-model ALWAYS` worked before and fails now. No known user. Say it in the message (see sentence 11), or keep it as it is.
4. **`test_080_option_parser` in `tests/splitgpg/tests.py` (commit 2).** This upstream test asks gpg for all its options and calls `qubes-gpg-client OPTION --garbage-1 --garbage-2` for each (`tests/splitgpg/tests.py:480-574` at `e6beabf`). From the error text it works out whether the option takes an argument.
   - With `e6beabf` the client prints `qubes-gpg-client: Forbidden --trust-model value: --garbage-1` (run). The test knows no such text, so it ends in `self.fail()` (`tests/splitgpg/tests.py:526`).
   - Before the patch the client printed `unrecognized option '--garbage-2'`, which the test understands (run).
   - Commit 1 does not break it: `Forbidden option: --trusted-key` is a text the test already treats as "option rejected" (run; `tests/splitgpg/tests.py:520-521`).
   - The test needs a Qubes system, so I did not run it. This is from the client's real output and the test's code.
   - Fixed in `6b15a63` with a special case for `--trust-model`.
5. **Not broken (checked):** `--always-trust` and `--trust-model always`, with a space or with `=`. That covers GPGME's `GPGME_ENCRYPT_ALWAYS_TRUST` (`--always-trust`, gpgme `src/engine-gpg.c:2612`). No other file in the tree names the changed options (`git grep`: only `doc/qubes-gpg-client.rst` and `gpg-client-wrapper`).

Two small things in the tree:
- `doc/qubes-gpg-client.rst:173` lists `--trust-model` without values. A short note "(only always, direct and auto)" would fit commit 2. `--trusted-key` was never listed there. (Done in `6b15a63`.)
- `gpg-client-wrapper:274-275` still lists `--trusted-key` among the options that take an argument. That is fine and should stay: it keeps the option and its value together, so that gpg-client prints the clear error. The same list already holds other rejected options.

---

## (e) Is the patch minimal, and is the split right?

- **Code:** minimal. Commit 1 removes one line. Commit 2 adds ten lines (five of them comment) in the place where the other option values are already checked. `opt_trusted_key` stays in the enum and in the long-option table on purpose: without it the error would be getopt's "unrecognized option" and not "Forbidden option: --trusted-key". Other rejected options are handled the same way. Using `errx()` with the client's value is in line with the code around it; the value was already checked to be printable (`src/gpg-common.c:328-332`).
- **Allow-list or deny-list:** the allow-list is the right choice (a deny-list misses "CLASSIC", as the mutation run shows). A stricter variant would allow only `always`. It would need a shorter justification, but it would break `auto` and `direct` for no gain. Keep the three.
- **Split:** right. One behaviour per commit, in the right order. Each commit passes its own tests (4 and 11), so the series can be bisected.
- **Build:** the new `check` target is only in `src/Makefile`. The top-level Makefile, the RPM spec and `debian/rules` do not call it, so the package build gains no new dependency. `git diff --check` is clean. Both commits build with `-Wall -Wextra -Werror`. `e6beabf` also builds and passes its tests with ASan and UBSan.
- **Not minimal in the tests:** `test_012` and `test_025` add no coverage over `test_010` and `test_020` as they are written (see c).

---

## The rewritten commits `5c68781` and `6b15a63`

What changed against the commits I reviewed (`git range-diff`):

- Commit 1: a new first paragraph in the message. `test_012` now uses a stub that reports it when gpg-client starts it.
- Commit 2: `strcasecmp()` instead of `strcmp()`, a new comment, a new message. `test_025` uses the new stub, `test_030` checks more, `test_031` is new. A special case in `tests/splitgpg/tests.py`. Two lines in `doc/qubes-gpg-client.rst`.

### Re-run on the rewritten commits

| Code | Test file | Result |
|---|---|---|
| v2.0.88 (`fc30cff`) | from `6b15a63` | 9 of 12 fail (010, 011, 012, 020 to 025) |
| `5c68781` | its own | 4 of 4 pass |
| `5c68781` | from `6b15a63` | 6 of 12 fail (020 to 025) |
| `6b15a63` | its own | 12 of 12 pass |
| `6b15a63`, built with `-fsanitize=address,undefined -Werror` | its own | 12 of 12 pass, no sanitizer report |

100 runs, 20 at a time: 0 failures, nothing left behind.

The new tests notice every change I made to the code:

| Change to `6b15a63` | Noticed? |
|---|---|
| gpg-client checks nothing, gpg-server checks everything | Yes: 012, 025 fail |
| `--trust-model` check only in gpg-server | Yes: 025 fails |
| `--trust-model` check only in gpg-client | Yes: 020 to 024 fail |
| `--trusted-key` allowed again | Yes: 010, 011, 012 fail |
| Deny-list of the four exact names | Yes: 021 fails |
| Allow `classic` too | Yes: 020, 021, 025 fail |
| Allow only `always` | Yes: 030, 031 fail |
| Exact-case comparison again | Yes: 030 fails |

### The new code

`strcasecmp()` against the three allowed names (`src/gpg-common.c:440-442` at `6b15a63`). It is sound:

- GnuPG ignores case as well (`gpg.c:2192-2207`), so an accepted spelling means the same model to GnuPG.
- Run against the new gpg-server, each case starting from a stored classic model: `always`, `ALWAYS`, `Always`, `aLwAyS`, `direct`, `Direct`, `DIRECT`, `auto` and `AUTO` are accepted. They leave trustdb.gpg byte-identical, the stored model classic, and no tofu.db. Every spelling of classic, pgp, tofu and tofu+pgp is rejected. So are `"always "`, `" always"`, `alwayss`, `alway` and the empty value.
- Neither program calls `setlocale()`, so `strcasecmp()` folds ASCII letters only.

### Status of each point

| Point | In the rewritten commits |
|---|---|
| 1. sops breaks, not mentioned | **Open.** Same result with `6b15a63` (run: exit 1, "Forbidden option: --trusted-key"). The message of `5c68781` does not mention sops. |
| 2. "The entry stays after the request" | **Open, with one more problem.** The words are still there, and gpg 2.4.4 still resets the entry on the next request (A1). New: the message now begins "In a backend whose gpg.conf has no trusted-key option (the default), GnuPG writes the key given with --trusted-key into the backend's trustdb.gpg ...". (i) The condition on the trust model is gone. In a backend whose gpg.conf has no trusted-key option but says `trust-model always` or `direct`, nothing is written (run, A14). (ii) The new condition is narrower than it has to be on gpg 2.4.4: with a trusted-key line in the backend's gpg.conf, three later requests still report TRUST_ULTIMATE (run, A14). So it should not be read as "a backend with a trusted-key line is not affected". |
| 3. tofu sentence incomplete | **Open.** The message line and the comment (`src/gpg-common.c:437-439`) still say only that tofu and tofu+pgp create tofu.db. |
| 3. "only change how the current request computes validity" | **Fixed.** The new text matches my runs (A3, A6, A12): none of the three changes the stored model or creates tofu.db, and always does not touch trustdb.gpg. Two small things are left. (i) "as a request without --trust-model does" is true for a default backend. In a backend whose gpg.conf says `trust-model always`, a request without the option creates nothing (A6). (ii) The last paragraph says the three models leave trustdb.gpg unchanged "also in a backend that has no trustdb.gpg yet". That contradicts the paragraph above it: direct and auto create the file there. `test_031` only checks which model later requests use. |
| 3. function names | **Gone.** The sentence was removed. |
| 4. `test_012`, `test_025` | **Fixed** (see the table above). |
| 4. `test_030` | **Partly.** It now also checks the TRUST_ status of each model, the model of a later request, and `ALWAYS`. That is good. But it still starts from a stored pgp model with no check due. In that state pgp, tofu and tofu+pgp also leave trustdb.gpg and the later model unchanged (A7). So it still does not show that the allowed models differ from the rejected ones. Starting from a stored classic model would show it (my runs A3 and A12). Small: the docstring of `test_031` says "store no model", but GnuPG does store one, pgp. |
| 5. upstream option-parser test | **Fixed.** The special case expects exactly what the client prints (run, A13). Not run on Qubes. |
| Small: capital spellings | **Fixed** in the code. |
| Small: doc line | **Done**, in the same form as the `--ignore-time-conflict` entry. |
| Small: pgp and classic sentence lacks "in a request that lists keys or checks a signature" | Open. |
| Small: rmdir right after `gpgconf --kill all` | Unchanged. Still not observed. |

One more thing, not part of the series: `git status --short` in the repository shows an untracked `tests/splitgpg/__pycache__/`. It is not from me. It should be removed before anything is added with `git add -A`.

### Suggested texts for the rewritten commits

First paragraph of `5c68781`:

> In a default backend (its gpg.conf sets neither trust-model nor trusted-key), a request that uses the trustdb (for example -k or --verify) makes GnuPG write the key given with --trusted-key into the backend's trustdb.gpg as ultimately trusted, and store ultimate validity for its user IDs. That outlasts the request: a later --verify from any client of the same backend, without --trusted-key, reports TRUST_ULTIMATE for signatures made with that key. GnuPG 2.4.5 and later keep the owner trust entry. Older versions (tested: 2.4.4) reset the entry on the next request but leave the stored validity, so the result is the same until the trustdb is rebuilt. This needs the key's public key in the backend's keyring.

And one new paragraph in `5c68781`, with the chosen handling (A or B in section d):

> This breaks sops, which passes "--trusted-key KEYID" on every encryption. --trusted-key was allowed for sops in d1b3dff.

The tofu line of `6b15a63`: the text given in section (a).

Last paragraph of `6b15a63`, second sentence:

> For always, direct and auto, --verify still works, reports the status of the chosen model, and leaves trustdb.gpg and the stored model unchanged. In a backend that has no trustdb.gpg yet, later requests still use pgp after direct and auto.

Comment in `src/gpg-common.c`:

```c
            // Allow only models that do not change the trust model stored
            // in trustdb.gpg and do not write to tofu.db: pgp, classic,
            // tofu and tofu+pgp can change the stored model (GnuPG stores
            // tofu as pgp), and tofu and tofu+pgp also write to tofu.db.
            // GnuPG reads model names in any case.
```

---

## What I would change before this goes out (rewritten commits)

1. Message of `5c68781`: replace the first paragraph and add the sops paragraph. Decide between A and B in section d.
2. Message of `6b15a63` and the code comment: use the fuller tofu text, and fix the sentence about a backend without trustdb.gpg.
3. `test_030`: run the allowed models against a backend whose stored model is classic, and, for always and direct, with a check due. Fix the docstring of `test_031`.
4. Optional: say "in a request that lists keys or checks a signature" in the pgp and classic line; best-effort rmdir in `stop_gpg_agent()`; remove `tests/splitgpg/__pycache__/`.

---

## Appendix: what I ran, and the output

All with `gpg (GnuPG) 2.4.4` on the host. "SRV" is gpg with the options that gpg-server always puts in front (`src/gpg-server.c:79-89`):

```sh
export LC_ALL=C
GPG="gpg --batch --no-tty"
SRV="gpg --no-tty --disable-dirmngr --photo-viewer=/bin/true --batch --exit-on-status-write-error"
# backend "owner": own key (ultimate) + imported third-party key X, then: $GPG --homedir owner --check-trustdb
# msg.asc: clearsigned by X.  Every case starts from a fresh copy of "owner".
trust()  { $SRV --homedir "$1" --status-fd 1 --verify msg.asc 2>/dev/null | grep -o 'TRUST_[A-Z]*' | head -1; }
model()  { $SRV --homedir "$1" --verbose --verify msg.asc 2>&1 | grep -o 'using [a-z+]* trust model' | head -1; }
stored() { $GPG --homedir "$1" --list-trustdb | grep -E '^rec +0, version' | grep -o -E 'tm=[0-9]+ .*nc=[0-9]+'; }  # tm=0 classic, tm=1 pgp, nc = time of next check
```

Keys were made with `--quick-gen-key UID ed25519 sign never`. Requests "to the unpatched/patched gpg-server" were sent with the same framing as `server()` in the test file.

### A1. `--trusted-key` on gpg 2.4.4: what is stored, and for how long

`$SRV --homedir H --trusted-key X -k`, then `--list-trustdb` after each step:

```
X (third-party key) = 9A47DE5B7FC18F6F8307B0D490EB86B2E7C5BB02
--- trustdb right after the request with --trusted-key X
rec    32, trust 9A47DE5B7FC18F6F8307B0D490EB86B2E7C5BB02, ot=6, d=0, vl=33, mo=0, f=01
rec    33, valid 5D37732B94F8261197D9C06B6BE8AE32B13A65A8, v=6, next=0, f=0, m=0
later request 1: TRUST_ULTIMATE
--- trustdb after later request 1 (no --trusted-key)
rec    32, trust 9A47DE5B7FC18F6F8307B0D490EB86B2E7C5BB02, ot=0, d=0, vl=33, mo=0, f=00
rec    33, valid 5D37732B94F8261197D9C06B6BE8AE32B13A65A8, v=6, next=0, f=0, m=0
later request 2: TRUST_ULTIMATE
--- trustdb after later request 2
rec    32, trust 9A47DE5B7FC18F6F8307B0D490EB86B2E7C5BB02, ot=0, d=0, vl=33, mo=0, f=00
rec    33, valid 5D37732B94F8261197D9C06B6BE8AE32B13A65A8, v=6, next=0, f=0, m=0
```

```
before:                         trust=TRUST_UNDEFINED ownertrust=[83FFEDFF3F3042D93C78C50EC79204EC1BFAABCB:6: ]
gpg: key 90EB86B2E7C5BB02 marked as ultimately trusted
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   2  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 2u
right after (not a request):    ownertrust=[83FFEDFF3F3042D93C78C50EC79204EC1BFAABCB:6: ]
later request 1 (--verify):     trust=TRUST_ULTIMATE ownertrust=[83FFEDFF3F3042D93C78C50EC79204EC1BFAABCB:6: ]
later request 2 (--verify):     trust=TRUST_ULTIMATE ownertrust=[83FFEDFF3F3042D93C78C50EC79204EC1BFAABCB:6: ]
later request 3 (--verify):     trust=TRUST_ULTIMATE ownertrust=[83FFEDFF3F3042D93C78C50EC79204EC1BFAABCB:6: ]
later request 4 (-k third key): pub validity=u uid validity=u
owner runs: gpg --yes --check-trustdb
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
after owner's forced check:     trust=TRUST_UNDEFINED ownertrust=[83FFEDFF3F3042D93C78C50EC79204EC1BFAABCB:6: ]
```

("ownertrust" is `--export-ownertrust`; it never lists X, see section b.)

Key not in the keyring, and requests that do not use the trustdb:

```
gpg: key 89ABCDEF01234567: no public key for trusted key - skipped
gpg: key 89ABCDEF01234567 marked as ultimately trusted
after: trust=TRUST_UNDEFINED ownertrust=[83FFEDFF3F3042D93C78C50EC79204EC1BFAABCB:6: ]

--trusted-key X --version  -> ownertrust=[83FF...ABCB:6: ] later trust=TRUST_UNDEFINED
--trusted-key X --list-config  -> ... later trust=TRUST_UNDEFINED
--trusted-key X --export-ownertrust  -> ... later trust=TRUST_UNDEFINED
--trusted-key X --trust-model always -k  -> ... later trust=TRUST_UNDEFINED
--trusted-key X --trust-model direct -k  -> ... later trust=TRUST_UNDEFINED
--trusted-key X --always-trust -k  -> ... later trust=TRUST_UNDEFINED
```

(The last block is shortened: the fingerprint is cut and repeated text is replaced by "...".)

The version difference, from source:

```
2.2.40 trustdb.c:338:   else if ((rec.r.trust.flags & 1))
2.4.4  trustdb.c:381:   else if ((rec.r.trust.flags & 1))
2.4.5  trustdb.c:402-403: else if ((rec.r.trust.flags & 1) && any_trusted_key_seen)
2.4.9  trustdb.c:420-421: else if ((rec.r.trust.flags & 1) && any_trusted_key_seen)
```

### A2. `--trust-model classic` against a default backend, by command

```
--trust-model classic --version                  -> stored [tm=1 mcl=2 nc=0]  later request: using pgp trust model
--trust-model classic --list-config              -> stored [tm=1 mcl=2 nc=0]  later request: using pgp trust model
--trust-model classic --export-ownertrust        -> stored [tm=1 mcl=2 nc=0]  later request: using pgp trust model
--trust-model classic --no-auto-check-trustdb -k -> stored [tm=1 mcl=2 nc=0]  later request: using pgp trust model
--trust-model classic -k                         -> stored [tm=0 mcl=2 nc=0]  later request: using classic trust model
--trust-model classic -K                         -> stored [tm=0 mcl=2 nc=0]  later request: using classic trust model
--trust-model classic --fingerprint              -> stored [tm=0 mcl=2 nc=0]  later request: using classic trust model
--trust-model classic --list-sigs                -> stored [tm=0 mcl=2 nc=0]  later request: using classic trust model
--trust-model classic --export                   -> stored [tm=1 mcl=2 nc=0]  later request: using pgp trust model
--trust-model classic --verify msg.asc           -> stored [tm=0 mcl=2 nc=0]  later request: using classic trust model
== same request, backend gpg.conf has no-auto-check-trustdb
--trust-model classic -k                         -> stored [tm=1 mcl=2 nc=0]  later request: using pgp trust model
```

(The path of msg.asc is shortened. I left out one case, `-e -r X`: the test key X cannot encrypt, so that run says nothing. A4 has the encryption case with a proper key.)

### A3. Stored model classic (owner ran `gpg --yes --trust-model classic --check-trustdb`), then one client request

```
--trust-model pgp -k         stored before [tm=0 mcl=2 nc=0] after [tm=1 mcl=2 nc=0]  trustdb.gpg CHANGED  no tofu.db  later request: using pgp trust model
--trust-model tofu -k        stored before [tm=0 mcl=2 nc=0] after [tm=1 mcl=2 nc=0]  trustdb.gpg CHANGED  tofu.db exists  later request: using pgp trust model
--trust-model tofu+pgp -k    stored before [tm=0 mcl=2 nc=0] after [tm=1 mcl=2 nc=0]  trustdb.gpg CHANGED  tofu.db exists  later request: using pgp trust model
--trust-model direct -k      stored before [tm=0 mcl=2 nc=0] after [tm=0 mcl=2 nc=0]  trustdb.gpg unchanged  no tofu.db  later request: using classic trust model
--trust-model always -k      stored before [tm=0 mcl=2 nc=0] after [tm=0 mcl=2 nc=0]  trustdb.gpg unchanged  no tofu.db  later request: using classic trust model
--trust-model auto -k        stored before [tm=0 mcl=2 nc=0] after [tm=0 mcl=2 nc=0]  trustdb.gpg unchanged  no tofu.db  later request: using classic trust model
--trust-model PGP -k         stored before [tm=0 mcl=2 nc=0] after [tm=1 mcl=2 nc=0]  trustdb.gpg CHANGED  no tofu.db  later request: using pgp trust model
```

Owner chose classic in gpg.conf instead:

```
stored before [tm=0 mcl=2 nc=0]
after client request [tm=1 mcl=2 nc=0]
after next request without --trust-model [tm=0 mcl=2 nc=0]
```

### A4. When a TOFU model creates tofu.db, and what it writes

```
--trust-model tofu --version                         -> no tofu.db
--trust-model tofu --list-config                     -> no tofu.db
--trust-model tofu --export-ownertrust               -> no tofu.db
--trust-model tofu -k                                -> tofu.db exists
--trust-model tofu -k nobody@nowhere.invalid         -> no tofu.db
--trust-model tofu -K                                -> tofu.db exists
--trust-model tofu --verify msg.asc                  -> tofu.db exists
--trust-model tofu --export                          -> no tofu.db
--trust-model tofu -k   (empty keyring)              -> no tofu.db
```

(tofu+pgp gave the same result in each of the first eight lines.)

After one `--trust-model tofu --verify`:

```
bindings rows: 1
   {'fingerprint': '9A47DE5B7FC18F6F8307B0D490EB86B2E7C5BB02', 'email': 'third@example.org', 'user_id': 'Third <third@example.org>', 'time': 1796075975, 'policy': 1}
signatures rows: 1
   {'binding': 1, 'origin': 'unknown', 'time': 1796075975}
```

With a recipient key that can encrypt, sent to the unpatched gpg-server:

```
--trust-model classic -e -r R  ... -> stored [tm=0 mcl=2 nc=0] no tofu.db
--trust-model tofu -e -r R     ... -> stored [tm=1 mcl=2 nc=0] tofu.db exists
--trust-model tofu+pgp -e -r R ... -> stored [tm=1 mcl=2 nc=0] tofu.db exists
```

### A5. `tofu` wipes stored validity

Backend where the owner certified X (`--quick-sign-key`), stored model classic. The client request is `--trust-model tofu -k`:

```
owner certified X:                       trust=TRUST_FULLY stored [tm=1 mcl=2 nc=0] validity records [v=6 v=5 ]
owner chose classic:                     trust=TRUST_FULLY stored [tm=0 mcl=2 nc=0] validity records [v=6 v=5 ]
client request to UNPATCHED gpg-server:  exit=0 server:[] gpg-stderr:[gpg: checking the trustdb]
right after:                             stored [tm=1 mcl=2 nc=0] validity records [v=6 v=0 ]
later request 1 (no --trust-model):     trust=TRUST_UNDEFINED stored [tm=1 mcl=2 nc=0]
later request 2 (no --trust-model):     trust=TRUST_UNDEFINED stored [tm=1 mcl=2 nc=0]
same request to PATCHED gpg-server (fresh copy):
  exit=1 server:[gpg-server: Forbidden --trust-model value: tofu] gpg-stderr:[]
  later request: trust=TRUST_FULLY stored [tm=0 mcl=2 nc=0]
```

Default (pgp) backend. A second certified key expires after 5 seconds, so a check becomes due. The first request after that decides:

```
before expiry:  trust(X)=TRUST_FULLY stored [tm=1 mcl=2 nc=1796076073]  (nc = expiry time of Y)
control, first request after expiry is a plain -k:              exit=0 server:[] gpg-stderr:[gpg: checking the trustdb | gpg: marginals needed: 3  completes needed: 1  trust model: pgp | gpg: depth: 0  valid:   1  signed:   1  trust: 0-, 0q, 0n, 0m, 0f, 1u]
   later request: trust(X)=TRUST_FULLY stored [tm=1 mcl=2 nc=0]
first request after expiry is --trust-model tofu -k (UNPATCHED): exit=0 server:[] gpg-stderr:[gpg: checking the trustdb]
   later request 1 (no --trust-model): trust(X)=TRUST_UNDEFINED stored [tm=1 mcl=2 nc=0]
   later request 2 (no --trust-model): trust(X)=TRUST_UNDEFINED stored [tm=1 mcl=2 nc=0]
   owner repairs with gpg --yes --check-trustdb:
   trust(X)=TRUST_FULLY
```

### A6. always, direct and auto

A check is due (made with `echo "X:4:" | gpg --no-auto-check-trustdb --import-ownertrust`):

```
stored [tm=1 mcl=2 nc=1]
--trust-model always --verify      -> GOODSIG  trustdb.gpg unchanged  stored [tm=1 mcl=2 nc=1]
--trust-model direct --verify      -> GOODSIG TRUST_MARGINAL  trustdb.gpg unchanged  stored [tm=1 mcl=2 nc=1]
--trust-model auto --verify        -> GOODSIG TRUST_UNDEFINED  trustdb.gpg CHANGED  stored [tm=1 mcl=2 nc=0]
```

No trustdb.gpg yet. First a backend whose gpg.conf says `trust-model always`, then a default backend:

```
== backend with gpg.conf 'trust-model always' and no trustdb.gpg yet
(no option)                        -> trustdb.gpg: (no trustdb.gpg)
always                             -> trustdb.gpg: (no trustdb.gpg)
direct                             -> trustdb.gpg: 942265bb355d
auto                               -> trustdb.gpg: 942265bb355d
== default backend without trustdb.gpg (never used), same four requests
(no option)                        -> trustdb.gpg: 942265bb355d
always                             -> trustdb.gpg: (no trustdb.gpg)
direct                             -> trustdb.gpg: 942265bb355d
auto                               -> trustdb.gpg: 942265bb355d
```

(The value is the start of the file's sha256.)

### A7. What `test_030` measures, for every model, in the test's own backend state

```
always       trustdb.gpg unchanged no tofu.db     stored [tm=1 mcl=2 nc=0]
direct       trustdb.gpg unchanged no tofu.db     stored [tm=1 mcl=2 nc=0]
auto         trustdb.gpg unchanged no tofu.db     stored [tm=1 mcl=2 nc=0]
pgp          trustdb.gpg unchanged no tofu.db     stored [tm=1 mcl=2 nc=0]
classic      trustdb.gpg CHANGED   no tofu.db     stored [tm=0 mcl=2 nc=0]
tofu         trustdb.gpg unchanged tofu.db exists stored [tm=1 mcl=2 nc=0]
tofu+pgp     trustdb.gpg unchanged tofu.db exists stored [tm=1 mcl=2 nc=0]
```

### A8. Parser checks against the patched gpg-server (`e6beabf`)

Every case started from stored pgp and X untrusted, and ended with "using pgp trust model, TRUST_UNDEFINED". Selected lines:

```
--comment --trusted-key=9A47...BB02 -k               exit=0 server:[] gpg-stderr:[]
--sender --trust-model=classic -k                    exit=0 server:[] gpg-stderr:[gpg: "--trust-model=classic" is not a proper mail address]
-u --trust-model=classic -k                          exit=0 server:[] gpg-stderr:[]
--digest-algo --trusted-key=9A47...BB02 -k           exit=0 server:[] gpg-stderr:[gpg: selected digest algorithm is invalid]
--compress-algo --trust-model=classic -k             exit=0 server:[] gpg-stderr:[gpg: selected compression algorithm is invalid]
--trust-mode classic -k                              exit=1 server:[Abbreviated option '--trust-mode' must be written as '--trust-model'] gpg-stderr:[]
--trusted 9A47...BB02 -k                             exit=1 server:[Abbreviated option '--trusted' must be written as '--trusted-key'] gpg-stderr:[]
--trust-model=Classic -k                             exit=1 server:[gpg-server: Forbidden --trust-model value: Classic] gpg-stderr:[]
--trust-model=classic  -k                            exit=1 server:[gpg-server: Forbidden --trust-model value: classic] gpg-stderr:[]
--trust-model= -k                                    exit=1 server:[gpg-server: Forbidden --trust-model value:] gpg-stderr:[]
--trust-model always --trust-model pgp -k            exit=1 server:[gpg-server: Forbidden --trust-model value: pgp] gpg-stderr:[]
--always-trust --trust-model=tofu -k                 exit=1 server:[gpg-server: Forbidden --trust-model value: tofu] gpg-stderr:[]
-k -- --trust-model classic                          exit=0 server:[] gpg-stderr:[gpg: Note: '--trust-model' is not considered an option | gpg: error reading key: No public key]
--trust-model auto -k                                exit=0 server:[] gpg-stderr:[]
--trust-model direct -k                              exit=0 server:[] gpg-stderr:[]
--trust-model always -k                              exit=0 server:[] gpg-stderr:[]
```

(Fingerprints are cut here. Also tried, same result: `-r`, `--default-key`, `--set-filename`, `--try-secret-key`, `-N`, `--encrypt-to` in front of an option-like word. The exit status 0 is gpg-server's own; it does not carry gpg's status.)

### A9. The sops command line, before and after the series

Recipient key R with an encryption subkey, imported into the backend, not trusted. `qubes-gpg-client` on PATH is the built gpg-client; `QREXEC_CLIENT_PATH` is a stub that starts the built gpg-server.

```
== [v2088]: sops encryption command through qubes-gpg-client-wrapper
before: trust record of R: []
$ qubes-gpg-client-wrapper --no-default-recipient --yes --encrypt -a -r C7024A84BFEE57CB0BC2A5CC0F06FBD05EF09EFE --trusted-key 0F06FBD05EF09EFE --no-encrypt-to
exit=0 stdout: -----BEGIN PGP MESSAGE-----
   stderr: gpg: key 0F06FBD05EF09EFE marked as ultimately trusted
   stderr: gpg: checking the trustdb
   stderr: gpg: marginals needed: 3  completes needed: 1  trust model: pgp
   stderr: gpg: depth: 0  valid:   2  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 2u
after: trust record of R: [ot=6, d=0, vl=33, mo=0, f=01]
later request without --trusted-key:  $ qubes-gpg-client --no-default-recipient --encrypt -a -r C7024A84BFEE57CB0BC2A5CC0F06FBD05EF09EFE --no-encrypt-to
exit=0 stdout: -----BEGIN PGP MESSAGE-----

== [c2 = e6beabf]: same command
before: trust record of R: []
exit=1 stdout:
   stderr: Forbidden option: --trusted-key
after: trust record of R: []
later request without --trusted-key:
exit=2 stdout:
   stderr: gpg: B7295FE6EB3982E2: There is no assurance this key belongs to the named user
   stderr: gpg: [stdin]: encryption failed: Unusable public key

== [c2]: what still works for a client that must encrypt to a key the backend does not trust
--trust-model always     exit=0 stdout: -----BEGIN PGP MESSAGE-----   trust record of R: []
--always-trust           exit=0 stdout: -----BEGIN PGP MESSAGE-----   trust record of R: []
--trust-model=always     exit=0 stdout: -----BEGIN PGP MESSAGE-----   trust record of R: []
```

(The second block is condensed: its two command lines are the same as in the first block.)

### A10. Tests: re-runs, changed code, stress

```
== v2088-with-c2-test: make -C src check exit=2    Ran 11 tests  FAILED (failures=9)
== c1-own-test: make -C src check exit=0           Ran 4 tests   OK
== c1-with-c2-test: make -C src check exit=2       Ran 11 tests  FAILED (failures=6)
== c2-own-test: make -C src check exit=0           Ran 11 tests  OK
== c2-asan (ASan+UBSan build)                      Ran 11 tests  OK      sanitizer reports: 0
```

```
== m3-denylist:          Ran 11 tests FAILED (failures=1)   FAIL: test_021_trust_model_classic_in_capitals
== m4-trusted-key-back:  Ran 11 tests FAILED (failures=3)   FAIL: test_010, test_011, test_012
== m5-client-only:       Ran 11 tests FAILED (failures=5)   FAIL: test_020, test_021, test_022, test_023, test_024
== m6-server-only:       Ran 11 tests OK
== m7-only-always:       Ran 11 tests FAILED (failures=2)   FAIL: test_030 (subtests direct, auto)
== m8-allow-classic-too: Ran 11 tests FAILED (failures=2)   FAIL: test_020, test_025
```

(These two blocks are condensed from the test output; the numbers are as printed.)

```
== stress: 32 parallel x 10 rounds
runs: 320 in 3s; non-zero exits: 0
socket dirs left by stress: 0
agents left by stress: 0
== are agent sockets still present right after 'gpgconf --kill all' returns?
tries=200  socket files still present right after kill: 0
```

Test file hashes match the log headers: `0faff46d8270a73b` (from `2418209`), `8708480d919aa55d` (from `e6beabf`).

### A11. Rewritten commits: tests, changed code, stress

Fresh builds from `git archive` of `fc30cff`, `5c68781` and `6b15a63`.

```
-- v2088-with-new-test: exit=1 Ran 12 tests in 0.209s FAILED (failures=9)
     FAIL: test_010_trusted_key
     FAIL: test_011_trusted_key_with_equals
     FAIL: test_012_trusted_key_via_client
     FAIL: test_020_trust_model_classic
     FAIL: test_021_trust_model_classic_in_capitals
     FAIL: test_022_trust_model_pgp
     FAIL: test_023_trust_model_tofu
     FAIL: test_024_trust_model_tofu_pgp
     FAIL: test_025_trust_model_via_client
-- 5c68781-own-test: exit=0 Ran 4 tests in 0.075s OK
-- 5c68781-with-6b15a63-test: exit=1 Ran 12 tests in 0.191s FAILED (failures=6)
     FAIL: test_020_trust_model_classic
     FAIL: test_021_trust_model_classic_in_capitals
     FAIL: test_022_trust_model_pgp
     FAIL: test_023_trust_model_tofu
     FAIL: test_024_trust_model_tofu_pgp
     FAIL: test_025_trust_model_via_client
-- 6b15a63-own-test: exit=0 Ran 12 tests in 0.143s OK
-- 6b15a63-asan-ubsan: exit=0 Ran 12 tests in 0.356s OK
     sanitizer reports: 0
```

```
-- m3-denylist: exit=1 Ran 12 tests in 0.147s FAILED (failures=1)
     FAIL: test_021_trust_model_classic_in_capitals
-- m4-trusted-key-back: exit=1 Ran 12 tests in 0.151s FAILED (failures=3)
     FAIL: test_010_trusted_key
     FAIL: test_011_trusted_key_with_equals
     FAIL: test_012_trusted_key_via_client
-- m5-client-only: exit=1 Ran 12 tests in 0.187s FAILED (failures=5)
     FAIL: test_020_trust_model_classic
     FAIL: test_021_trust_model_classic_in_capitals
     FAIL: test_022_trust_model_pgp
     FAIL: test_023_trust_model_tofu
     FAIL: test_024_trust_model_tofu_pgp
-- m6-server-only: exit=1 Ran 12 tests in 0.146s FAILED (failures=1)
     FAIL: test_025_trust_model_via_client
-- m7-only-always: exit=1 Ran 12 tests in 0.134s FAILED (failures=4)
     FAIL: test_030_allowed_trust_models
     FAIL: test_031_allowed_trust_models_without_trustdb
-- m8-allow-classic-too: exit=1 Ran 12 tests in 0.151s FAILED (failures=3)
     FAIL: test_020_trust_model_classic
     FAIL: test_021_trust_model_classic_in_capitals
     FAIL: test_025_trust_model_via_client
-- m9-exact-case-again: exit=1 Ran 12 tests in 0.140s FAILED (failures=1)
     FAIL: test_030_allowed_trust_models
-- m10-client-skips-all-checks: exit=1 Ran 12 tests in 0.146s FAILED (failures=2)
     FAIL: test_012_trusted_key_via_client
     FAIL: test_025_trust_model_via_client
```

(Failed subtests of one test are listed once.)

```
runs: 100; non-zero exits: 0
socket dirs left: 0; agents left: 0; temp dirs left: 0
```

### A12. Rewritten commits: spellings against the new gpg-server

Each case starts from a stored classic model (`gpg --yes --trust-model classic --check-trustdb`). The request is `--trust-model VALUE -k`.

```
[always]     exit=0 server:[] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[ALWAYS]     exit=0 server:[] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[aLwAyS]     exit=0 server:[] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[direct]     exit=0 server:[] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[DIRECT]     exit=0 server:[] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[auto]       exit=0 server:[] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[AUTO]       exit=0 server:[] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[Classic]    exit=1 server:[gpg-server: Forbidden --trust-model value: Classic] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[PGP]        exit=1 server:[gpg-server: Forbidden --trust-model value: PGP] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[TOFU]       exit=1 server:[gpg-server: Forbidden --trust-model value: TOFU] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[Tofu+PGP]   exit=1 server:[gpg-server: Forbidden --trust-model value: Tofu+PGP] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[always ]    exit=1 server:[gpg-server: Forbidden --trust-model value: always] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[ always]    exit=1 server:[gpg-server: Forbidden --trust-model value:  always] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[alwayss]    exit=1 server:[gpg-server: Forbidden --trust-model value: alwayss] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[alway]      exit=1 server:[gpg-server: Forbidden --trust-model value: alway] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
[]           exit=1 server:[gpg-server: Forbidden --trust-model value:] gpg-stderr:[]
      -> trustdb.gpg unchanged, stored [tm=0 mcl=2 nc=0], no tofu.db
```

(Selected lines. Also tried, with the matching result: `Always`, `Direct`, `classic`, `CLASSIC`, `pgp`, `tofu`, `tofu+pgp`.)

### A13. What the upstream option-parser test gets from the client

A copy of the built gpg-client under the name `qubes-gpg-client`, called as `./qubes-gpg-client OPTION --garbage-1 --garbage-2`. `v2088` is `fc30cff`, `o2` is `e6beabf`, `n2` is `6b15a63`. `$` marks the end of the line.

```
v2088  --trust-model  stderr: ./qubes-gpg-client: unrecognized option '--garbage-2'$
v2088  --trusted-key  stderr: ./qubes-gpg-client: unrecognized option '--garbage-2'$
o2     --trust-model  stderr: qubes-gpg-client: Forbidden --trust-model value: --garbage-1$
o2     --trusted-key  stderr: Forbidden option: --trusted-key$
n2     --trust-model  stderr: qubes-gpg-client: Forbidden --trust-model value: --garbage-1$
n2     --trusted-key  stderr: Forbidden option: --trusted-key$
tests.py at e6beabf has a special case for --trust-model: 0   at 6b15a63: 1
```

The special case at `6b15a63` (`tests/splitgpg/tests.py:515-520`) expects `"qubes-gpg-client: Forbidden --trust-model value: --garbage-1\n"`.

### A14. `--trusted-key` and the backend's gpg.conf; sops with `6b15a63`

The backend's gpg.conf has its own trusted-key line (the owner's key). Request `--trusted-key X -k`, then three later requests, gpg 2.4.4:

```
before:                         trust=TRUST_UNDEFINED ownertrust=[83FFEDFF3F3042D93C78C50EC79204EC1BFAABCB:6: ]
gpg: key 90EB86B2E7C5BB02 marked as ultimately trusted
gpg: checking the trustdb
gpg: depth: 0  valid:   2  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 2u
later request 1 (--verify):     trust=TRUST_ULTIMATE ownertrust=[83FFEDFF3F3042D93C78C50EC79204EC1BFAABCB:6: ]
later request 2 (--verify):     trust=TRUST_ULTIMATE ownertrust=[83FFEDFF3F3042D93C78C50EC79204EC1BFAABCB:6: ]
later request 3 (--verify):     trust=TRUST_ULTIMATE ownertrust=[83FFEDFF3F3042D93C78C50EC79204EC1BFAABCB:6: ]
```

The backend's gpg.conf has no trusted-key line but sets a trust model. Same request. (The gpg.conf line is removed again before the later request.)

```
gpg.conf 'trust-model always', request --trusted-key X -k -> trust record of X: []  later request (default backend again): TRUST_UNDEFINED
gpg.conf 'trust-model direct', request --trusted-key X -k -> trust record of X: []  later request (default backend again): TRUST_UNDEFINED
```

The sops command line through `gpg-client-wrapper`, gpg-client and gpg-server of `6b15a63`:

```
exit=1 stdout: [] stderr: [Forbidden option: --trusted-key ]
```

VERDICT: CHANGES-NEEDED
