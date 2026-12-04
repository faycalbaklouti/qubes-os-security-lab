# Lane S6 — Hostile Opposite-Family Review (verify-opus-s6)

- **Reviewer:** `anthropic/claude-opus-5-5` (direct), subagent run on 2026-12-04.
- **Scope:** findings `S6-01`..`S6-17` and all 21 patch files in `lane-s6/patches/`. These were read-only: nothing in `lane-s6/`, `tracker/`, `repos/` or dom0 was modified.
- **Workspace:** `/srv/qubes-lab/runs/saturation-20261204/verify-opus-s6/`, which holds all clones, containers, logs and fix branches.
- **Important limit:** this is one Opus review. It does **not** replace the required `claude-fable-5-2` + direct `gemini-4-carbon` adversarial sign-off. Do not count it as that.

## 1. Bottom line

1. **No finding meets the strict QSB bar.** Every "QSB Candidate" / "QSB-Adjacent" label in `lane-s6/findings.md` must be **downgraded to non-QSB**: `S6-09`, `S6-03`, `S6-02`, `S6-07a` and `S6-15`. Each needs one of these: an opt-in package, a non-default setting or topology, a dom0-internal failure, or it only affects the qube's own boot.
2. **Three patches have real regressions.** Each one was reproduced here, and a tested surgical fix is in section 4.
   - **`S6-01` (`qfile-unpacker`)**: on `main`, the patch **leaks the transfer bind mount** on every other `qvm-copy`. On **both** branches it **breaks users whose `~/QubesIncoming` is a symlink**.
   - **`S6-03` (`qrexec-daemon`)**: the patch **fails an upstream test**, `qrexec/tests/socket/daemon.py::TestDaemon::test_new_style_request`, on both `main` and `release4.3`.
   - **`S6-04` (policy)**: two of its three bugs come only from a **synthetic test fixture**. Its "fix" for one of them turns an upstream fail-closed `deny` into an `ask` prompt, which is a policy relaxation.
3. **Two claims are refuted at their premise.**
   - `S6-07b`: real kernels always print the swap lines, so the crash cannot happen.
   - `S6-07a`: `gptfix` never runs in dom0 or a storage domain, only inside the guest's own initramfs.
4. **Everything else is technically confirmed, and its patch looks correct.** That covers `S6-05/06/08/10/11/12/13/14/16/17`, plus the core of `S6-02`, `S6-09` and `S6-15`.
5. **Stacking is clean.** All 21 patch files apply with `git am --whitespace=error` on the tracker baselines, with 0 `git diff --check` lines. Every resulting tree is **byte-identical** to lane-s6's tested branch (`logs/stack.log`). The baselines are:
   - core-agent-linux: `11320`, `11321`, `h12-04`, plus the 13-commit agent bundle on `main`;
   - qrexec: `11331a` and `h02`;
   - qubesdb: `11322-01` and `11322-02`;
   - vchan-xen: `11327b`;
   - u2f: `h07`;
   - the split-ssh, pdf-converter and imgconverter frontier series;
   - the second-pass split-gpg, split-gpg2, usb-proxy and linux-utils patches.
6. **Freshness.** I cloned all 17 audited repos fresh from GitHub today. Every `main` and `release4.3` head still equals the SHA recorded in `lane-s6/coverage-ledger.md`. Live dom0 package freshness against `latest + security-testing` was **not verified**, because I did not update dom0.

## 2. Verdict table (most important first)

| ID | Lane label | Technical claim | Threat-model verdict | Patch verdict |
|---|---|---|---|---|
| S6-09 yubikey | QSB Candidate | **PASS**: full PAM bypass reproduced with real Fedora 41/44 OpenSSL, PAM and `pamtester` | **DOWNGRADE → non-QSB**: needs the opt-in package, a manual PAM edit and an empty or invalid key. The NitroKey variant also needs a compromised sys-usb | **PASS** (minor: restore the deleted NitroKey comments) |
| S6-03 qrexec-daemon | QSB Candidate | **PASS**: the fallback drops `requested_source` | **DOWNGRADE → non-QSB**: needs opt-in RemoteVM relaying **and** a policy-daemon outage or malformed reply. No attacker-triggerable daemon failure was shown | **REGRESSION → fix 4.2** |
| S6-02 qubes-firewall | QSB-Adjacent | **PASS**: IPv6 fail-open reproduced at packet level with real nft and kernel netfilter. The NetworkManager half was confirmed on the **live** default sys-net | **DOWNGRADE → non-QSB**: affects IPv6 sources only, which need the non-default `ipv6` feature | **PASS** |
| S6-07a gptfixer | QSB-Adjacent | **PASS** (parser logic) | **REFUTE "dom0/storage domain"** → non-QSB self-DoS. It runs only in the guest's own initramfs | **PASS** (by code review) |
| S6-15 u2f | QSB-Adjacent | **PASS**: CBOR requests get `CTAPHID.MSG` replies, which Fedora's `python3-fido2` rejects | **DOWNGRADE → non-QSB** (interop and reliability) | **PASS** (upstream 73/73) |
| S6-01 qfile-unpacker | non-QSB | **PASS** (see 3.6) | non-QSB (intra-VM) — **agree** | **REGRESSION ×2 → fix 4.1** |
| S6-05 qubesdb | non-QSB | **PASS**, but **unreachable** | non-QSB, **no security impact demonstrated** | **PASS** |
| S6-13 split-gpg2 | non-QSB | **PASS** | non-QSB — agree | **PASS** |
| S6-07b meminfo-writer | non-QSB | **REFUTE trigger** (swap lines always present) | non-QSB code hygiene only | **PASS** |
| S6-14 split-ssh | non-QSB | **PASS** | non-QSB — agree | **PASS** (note the vault-name limit) |
| S6-11 snapd-helper | non-QSB | **PASS** | non-QSB — agree | **PASS** |
| S6-08 usb-proxy | non-QSB | **PASS** (`cleanup()` trailing `\` confirmed upstream) | non-QSB — agree | **PASS** (review and syntax checks only) |
| S6-12 split-gpg | non-QSB | **PASS** (`case 0xF4` lacks `total_size = 4`) | non-QSB — agree | **PASS** |
| S6-16 pdf-converter | non-QSB | **PASS** | non-QSB — agree | **PASS** |
| S6-17 img-converter | non-QSB | **PASS** | non-QSB — agree | **PASS** |
| S6-04 policy/CLI | non-QSB | **REFUTE** `KeyError: 'guivm'` and the `uuid:` relayvm bug; **PASS** for the `--path` crash | non-QSB | **SEMANTICS REGRESSION → fix 4.3** |
| S6-06 vchan-xen | non-QSB | **PASS** | non-QSB — agree | **PASS** |
| S6-10 shutdown-idle | non-QSB | **PASS** | non-QSB — agree | **PASS** |

## 3. Per-item detail

### 3.1 S6-09 — qubes-app-yubikey PAM bypass

**Verdict:** PASS (technical) / DOWNGRADE to non-QSB / patch PASS.

**How it was tested**
- I built the **real RPM** from the spec, for upstream and for the patch, and installed it.
- I added a PAM service with `auth include yubikey` followed by `auth required pam_deny.so`. Only `yk-auth` can grant access.
- I drove it with `pamtester`, both as root (like lightdm) and as an unprivileged `qubes`-group user (like the screen locker).
- Platforms: Fedora 41 (OpenSSL 3.2.6, PAM 1.6.1; dom0's base) and Fedora 44 (OpenSSL 3.5.9, PAM 1.7.2).
- A mock `qvm-run` runs the real command string through `sh -c`. A fake `ykchalresp` computes the true HMAC only while a "token" is present.

**Upstream result (both Fedoras): login is granted when**
- the key file is the default comment-only `yk-secret-key.hex` and no token is present (T1, T1u);
- the key is `0xINVALIDHEX` or `abc` (T2, T2b);
- `login-pass` is set, the key is empty and no token is present (T7d);
- the NitroKey secret is invalid and sys-usb replies `00000000` (T8b).

The NitroKey case with an empty reply (T8a) is denied. So the NitroKey variant **needs a compromised sys-usb**.

**Patched result**
- Every case above is denied.
- These still work: valid key + token, the README's "AA BB CC" key format, password + token, the documented hashed password, and NitroKey HOTP with the counter persisted.

**Regression checks**
- The patch's new `qvm-run ... -p -- "$vm" cmd` form parses exactly like upstream. I checked this against the real R4.3 `qubesadmin` parser on Python 3.13 and 3.14 (`VMNAME='sys-usb'`, `cmd_args=[]`).
- `sg qubes -c` works with Fedora 41/44 `shadow-utils`.
- The new `0750/0640 root:qubes` file modes still let a `qubes`-group user log in.

**Threat model**
- The official doc (`doc.qubes-os.org/.../mfa.html`) makes every step opt-in: install `qubes-yubikey-dom0`, paste the key (step 4), then hand-edit a PAM file (step 6).
- The RPM has no `%post` that edits PAM.
- The live lab dom0 does **not** have the package installed.
- So only users who enabled the PAM line with an empty or invalid key are affected. That is not a common installation, so it is **non-QSB**. It is still a real fail-open worth fixing (advisory folder `02-outside-threat-model-worth-fixing`).

**Patch notes**
- The patch deletes the five upstream NitroKey3 setup comment lines. Restore them; deleting them is not minimal.
- Behaviour change: NitroKey login now **fails** if `sudo -n tee` cannot save the HOTP counter. Upstream granted login without advancing the counter, which allows OTP replay. The new behaviour is arguably better, but document it.

**Container note:** in the fc41 image, root's `sudo` fails because `pam_unix` account management fails there. Upstream's counter write fails the same way. On fc41 only, test T8c used a clearly labelled NOPASSWD `sudo` shim. Fedora 44 used the real `sudo`.

**Evidence:** `logs/s6-09-e2e-pam.log`, `logs/s6-09-e2e-pam-fc41-sudoshim.log`, `logs/s6-09-qvm-run-argparse.log`, harness `s6-09/run.sh`.

### 3.2 S6-03 — qrexec-daemon fallback drops `requested_source`

**Verdict:** PASS (technical) / DOWNGRADE to non-QSB / **patch REGRESSION, fixed in 4.2**.

**The claim is real at source level**
- When `policy.sock` cannot be reached, or returns a malformed reply, the daemon runs `execl(policy_program, "qrexec-policy-exec", "--", remote_domain_name, target_domain, requested_service_name, NULL)`.
- That call drops the `source_domain` that the VM sent in `MSG_TRIGGER_SERVICE4`.
- So a relayed RemoteVM call would be judged as if the relay qube itself made it.

**Why non-QSB**
- RemoteVM relaying is opt-in.
- The fallback only runs when the dom0 policy daemon is down or misbehaving.
- I found no input that lets a VM make the daemon fail. The suspected chain through S6-04's `KeyError` does **not** exist with real qubesd data (see 3.4).
- In the fallback, the sending VM is judged as itself, so a VM gains nothing beyond its own rights.

**Sub-claims**
- "Uninitialized `*policy_source`" cannot happen in shipped code: the only caller, `handle_execute_service_child()`, sets `policy_source = NULL`. The lane's test uses a fake `0xdeadbeef` value.
- The memory leaks are real but harmless (short-lived child process).
- The DispVM left behind when `admin.vm.Start` fails is a real, minor resource leak.

**The patch's C changes are correct.** I checked each one:
- Every field is `strdup()`'d, so `free(result)` is safe. Upstream's "points into the same buffer" comment is out of date.
- `negotiate_connection_params()` and `handle_daemon_handshake()` never close `s`, so the new `close(s)` calls are not double closes.
- `target` stays valid until `free(dispvm_buf)`.
- The new `goto kill` only kills newly created DispVMs.
- It builds clean under clang 19 `-Wall -Wextra -Werror` with ASan+UBSan.

**Regression**
- Upstream's own socket test suite runs the compiled daemon over `libvchan-socket`. Lane-s6 never ran it.
- It passes **47/47** on both baselines.
- With the lane patch it passes **46 of 47** on both branches.
- `TestDaemon::test_new_style_request` sends `MSG_TRIGGER_SERVICE4` with `source_domain` equal to the VM's **own name**, with no policy socket present. It now gets `MSG_SERVICE_REFUSED` (515) instead of `MSG_EXEC_CMDLINE` (512). The daemon log says `Refusing fallback ... requested_source 'domain_name'`.
- Everyday calls are unaffected: `qrexec-client-vm` leaves `source_domain` empty unless `--source-qube` is given.
- But the patch fails upstream CI, and it refuses a self-asserted source during policy-daemon outages.

**Fix (4.2):** refuse the fallback only when the requested source differs from the calling VM.
- Result: socket tests **47/47** on both branches.
- Lane's harness: **5/5 PASS** on fixed `main` and fixed `release4.3`. Its Test 2 (`remote-untrusted` asserted by `relay-vm`) is still refused.
- This also fills the gap that findings.md cites `logs/s6-03-qrexec-daemon-r43-after.log`, which does not exist in `lane-s6/logs/`. My r43 post-fix run is `logs/s6-03-lane-harness-v-release4.3-s6{,-fix}.log`.

**Other test results**
- Non-socket qrexec suite: identical on baseline, lane patch and fix (main 233 passed / 62 skipped; r43 217 passed / 62 skipped).
- The full suite (including `socket/agent.py`) hangs at the same place on baseline and patched in this container, so it is environmental. No agent code is touched.

**Reproduce the regression**
```
V=/srv/qubes-lab/runs/saturation-20261204/verify-opus-s6
podman run --rm -e TMO=700 -v $V/s6-04:/w:ro,Z -v $V/src/qubes-core-vchan-socket:/src/qubes-core-vchan-socket:ro,Z \
  -v $V/s6-03:/s:ro,Z localhost/verify-opus-s6-fc41-qrexec bash /s/run-suite2.sh tree-v-main-s6 -q -rfE qrexec/tests/socket/daemon.py
# lane patch: "1 failed, 46 passed"; baseline (tree-v-main-base) and fix (tree-v-main-s6-fix): "47 passed"
```

**Evidence:** `logs/s6-03-socket-daemon-*.log`, `logs/s6-03-lane-harness-*.log`, `logs/s6-04-qrexec-nonsocket-*.log`, `logs/s6-03-04-qrexec-policy-tools-*.log`.

### 3.3 S6-02 — qubes-firewall fails open on a scoped IPv6 RDNSS entry

**Verdict:** PASS (technical) / DOWNGRADE to non-QSB / patch PASS.

**Live, read-only facts from the lab (Qubes 4.3.2)**
- sys-net is a `fedora-44-xfce` AppVM and `qubes-firewall` is active in it. NetVMs and ProxyVMs enable it by default (`qubes-sysinit.sh`).
- `/etc/resolv.conf` is a regular file "Generated by NetworkManager", containing the real upstream nameserver.
- NetworkManager runs with `rc-manager=file` and `dns=default`.
- sys-net has **no `ipv6` feature**.
- NetworkManager's `merge_one_l3cd()` (`src/core/dns/nm-dns-manager.c`) appends `%<ifname>` to IPv6 link-local nameservers. So on a network that advertises link-local RDNSS, a default sys-net **will** contain `nameserver fe80::…%wlp…`.

**Packet-level test**
- Setup: real `qubesagent/firewall.py` from each branch, real `nft` (Fedora 41, nft 1.0.9), and real kernel netfilter.
- Topology: three network namespaces with a `vif5.0` link, using a fake QubesDB. This is a source-bound test, **not** a live Qubes PoC.
- Upstream, both branches: after tightening both qubes from `accept` to `drop` while `fe80::1%eth0` is in resolv.conf:
  - **IPv4 is blocked (0/3)**;
  - **IPv6 still passes (3/3)**, and the kernel chain still says `accept`.
- Both the normal load and the fallback "drop" fail on the same nft syntax error.
- A qube that connects fresh while the entry is present fails **closed** (0/3).
- Patched: IPv6 is blocked (0/3), the chain becomes `reject with icmpv6 admin-prohibited`, and a fresh `accept` works (3/3).
- On Fedora 44 (nft 1.1.6), the same nft rejection was observed. That run's probe then hung, because GNU `timeout` cannot work in this rootless container (exit 125).

**Why non-QSB**
- `dns_addresses(4)` only accepts lines with exactly three dots, so IPv4 rules are **never** affected.
- IPv6 sources only exist when the user enables the non-default `ipv6` feature.
- Users' AppVM rules are enforced in sys-firewall. Its resolv.conf only holds `10.139.1.1` and `10.139.1.2` (written by `setup-ip`), so it never sees scoped entries.
- Impact therefore needs: `ipv6` enabled, **plus** a qube directly behind sys-net (or tightened sys-firewall rules), **plus** link-local RDNSS. Even then the failure is logged and shown to the user via `notify-send`.

**Patch:** `ipaddress` is already imported on both branches, scope IDs are stripped, a missing resolv.conf is handled, and `sd_notify` is fixed. No regression found.

**Evidence:** `logs/s6-02-netns-packet-test.log` (Fedora 41, all four trees), `logs/s6-02-netns-packet-test-fc44.log` (Fedora 44, nft 1.1.6: baseline `v-main-base` hits the same nft rejection, while patched `v-main-s6` applies the tightened rules with no nft error; both runs then hung on the packet probe in this container and were stopped, so fc44 has no packet counts after tightening), harness `s6-02/run.sh` + `s6-02/driver.py` + `s6-02/fakeqdb/qubesdb.py`.

### 3.4 S6-04 — RemoteVM GuiVM lookup and the `--path` crash

**Verdict:** REFUTE (2 of 3 bugs) / patch semantics regression, fixed in 4.3.

**The fixture is synthetic**
- Lane's test builds a RemoteVM entry with **no `guivm` key**, a `"relayvm": "uuid:…"` value, and extra `uuid:<uuid>` keys inside `domains`.
- Real qubesd output never looks like that. `qubes/api/internal.py` `get_system_info()` (both `main` and `release4.3`) always emits `"guivm"` (a name, or `None`) and `"relayvm"` (a name, or `None`), keyed by qube name only.

**With real-shaped system info, upstream already behaves correctly**
- `ask` for a RemoteVM source returns a clean `result=deny` with no prompt. This is deliberate: "source domain has no GuiVM".
- A `deny notify=yes` notification reaches dom0.
- A name-form `relayvm` authorizes correctly.
- **Only `--path` is a real bug.** `get_result()` uses `args.path` on a list and raises `AttributeError`. It is a CLI crash with no security impact.

**What the patch changes**
- With the patch, the same `ask` now **prompts on the relay qube's GuiVM** and can return `allow`.
- That turns upstream's fail-closed behaviour for RemoteVM sources into an approvable prompt. It is a policy relaxation for an opt-in feature, not a bug fix.

**Fix (4.3):** keep `--path` and the notification changes, and restore upstream's `deny` in `AgentAskResolution`.
- Real-shaped test: A = `result=deny`, D = rc 0, on both branches.
- Non-socket suites: main 233 passed, r43 217 passed.

**Evidence:** `logs/s6-04-realshape.log`, `logs/s6-04-fix2.log`, test `s6-04/test_s6_04_realshape.py`.

### 3.5 S6-07a — gptfixer, wrong `MyLBA` accepted

**Verdict:** PASS (logic) / REFUTE the dom0 or storage-domain placement / patch PASS.

**Where it really runs**
- `gptfix` is only packaged in `qubes-kernel-vm-support` (VM side).
- It is only called by the guest's initramfs (`dracut/simple/init.sh`, `dracut/full-dmroot/qubes_cow_setup.sh`, `initramfs-tools/qubes_vm`), as `gptfix fix /dev/xvda`, on the guest's **own** disk.
- If it fails, the script takes the "no partitions" branch.
- An AppVM cannot persist a crafted GPT on its `xvda`: writes go to a discarded snapshot.
- Worst case is the qube breaking its own boot: non-QSB.

**The patch is safe by code review**
- `main()` reads the primary header at LBA 1 first. It only reads the header at `sectors - 1` if the primary is invalid.
- A well-formed disk never shows a `MyLBA` that differs from where it was read, so `return 0` only rejects spec-violating headers.

**Tests**
- Lane's harness, re-run on Fedora 41: fails on baseline and passes on patched, both branches.
- Upstream's loop-device `gptfixer/test.sh` was **not** run: rootless containers cannot attach loop devices, and I avoided sudo on the shared host.

**Evidence:** `logs/s6-c-lane-tests-fc41.log`, `logs/s6-07a-gptfix-resize.log` (shows `gpt: d.img is not a block device`).

### 3.6 S6-15 — qubes-app-u2f CBOR replies use the wrong command

**Verdict:** PASS / DOWNGRADE to non-QSB / patch PASS.

**The claim holds**
- Upstream `_handle_ctaphid_request()` always replies with `CTAPHID.MSG`.
- The INIT reply advertises CBOR capability, because `caps` sums every member with a `handle_ctaphid_<name>` method.
- Fedora 41's `python3-fido2-1.1.2` `CtapHidDevice.call()` raises `CtapError(INVALID_COMMAND)` when `r_cmd != TYPE_INIT | cmd`.

**Test results**
- Upstream `qubesctap/tests`: 73/73 on both baseline and patched.
- Lane's test: fails 4/4 on baseline, passes 4/4 on patched.

**Why non-QSB:** a misbehaving sys-usb can only break its own token transport (denial of service), with no data leak or code execution. Browsers probably hide the framing bug by falling back to U2F.

**Evidence:** `logs/s6-15-u2f.log`.

### 3.7 S6-01 — qfile-unpacker (setuid root)

**Verdict:** claims PASS / non-QSB (agree) / **patch REGRESSION ×2, fixed in 4.1**.

**How it was tested:** real `qfile-agent` talking to a setuid-root `qfile-unpacker`, run as an unprivileged `user`, in a privileged Fedora 41 container. Everything built with `-Wall -Wextra -Werror`.

**Upstream behaviour (confirms the claims)**
- An unprivileged user makes the setuid unpacker do a **root bind mount** on a root-owned directory. This happens on both `main` and r43 (T3).
- On `main` only, the same user makes it **unmount a root-owned tmpfs** (T4: "still mounted: 0").
- Both are intra-VM issues: the default user has passwordless root, so non-QSB.
- The patch blocks both cases on both branches.

**Regression A (`main` only): leaked bind mount**
- Four `qvm-copy`s in a row leave **1, 0, 1, 0** bind mounts on `~/QubesIncoming/work`. Two concurrent copies leave **1**. Upstream and r43 leave **0**.
- Cause: the patched `is_mounted_same_dev()` checks `statx(AT_FDCWD, ".")`, and `"."` keeps pointing at the directory *underneath* the mount that this same process just created.
- (`umount2(".")` is fine: `umount` looks up its path with `LOOKUP_MOUNTPOINT`, which steps into that mount. r43 relies on this already.)
- This mount is the inter-VM protection from commit `efc7d4d1`. Leaking it leaves stale mount entries, and moving files out of the folder hits EXDEV (`mv` falls back to copy + delete).

**Regression B (`main` and r43): symlinked `~/QubesIncoming`**
- Opening `~/QubesIncoming` with `O_NOFOLLOW` breaks any user who symlinked it to another directory they own.
- The patched build fails with: `Failed to open directory /home/user/QubesIncoming (error type: Not a directory)`.
- Upstream works.

**Fix (4.1)**
- On `main`, detect the mount by looking up the directory **by name from the parent fd**.
- On both branches, drop `O_NOFOLLOW` **only** for `~/QubesIncoming`. The owner check on the opened fd still applies.
- Verified with the fix on both branches:
  - 0 leaked mounts on every sequential and concurrent copy;
  - the symlink case works;
  - the root-owned target is still refused (T3), as are the root tmpfs (T4) and a `~/QubesIncoming` symlinked to a root-owned dir (T6).

**Reproduce**
```
V=/srv/qubes-lab/runs/saturation-20261204/verify-opus-s6; D=$V/s6-01
podman run --rm --privileged -v $D:/w:ro,Z localhost/verify-opus-s6-fc41-filecopy bash /w/run2.sh v-main-s6 /w/ag-v-main-s6 /w/lu-main
#   -> T1.1..T1.4 "bind mounts left ...: 1,0,1,0"; T5 "bind mounts left: 1"
podman run --rm --privileged -v $D:/w:ro,Z localhost/verify-opus-s6-fc41-filecopy bash /w/run.sh  v-release4.3-s6 /w/ag-v-release4.3-s6 /w/lu-release4.3
#   -> T2 "rc=1 ... Not a directory"
# In a real qube with the lane patch: after one qvm-copy, `grep QubesIncoming /proc/self/mountinfo` still lists a bind mount.
```

**Evidence:** `logs/s6-01-qfile-unpacker-e2e.log`, `logs/s6-01-qfile-unpacker-e2e-2.log`, `logs/s6-01-qfile-unpacker-e2e-fix.log`.

The T3 line in `run.sh` reads 0 for every tree because of a FIFO-ordering bug in that harness. Use `run2.sh` T3 instead.

### 3.8 S6-05 — qubesdb client length wraparound

**Verdict:** PASS (technical) / non-QSB, no security impact demonstrated / patch PASS.

**The bug is real:** `malloc(hdr.data_len + 1)` wraps to 0 when `data_len` is `0xFFFFFFFF`.

**Nobody can send that value**
- `sanitize_hdr()` in the daemon rejects any header with `data_len >= QDB_MAX_DATA` (3072). That covers both local clients and vchan peers, so stored values are always under 3072 bytes.
- Clients only connect to fixed, root-owned socket paths, with no environment override.
- So only a malicious root or dom0 daemon could send it.

**Patch is safe**
- A missing key (`QDB_RESP_ERROR_NOENT`) still maps to `ENOENT`, so Python's `read()` still returns `None`.
- Only genuine protocol errors become `EPROTO`.

**Tests:** lane's harness re-run on Fedora 41 fails on baseline (8 failure or sanitizer lines) and passes 5/5 on patched, on both branches (`logs/s6-c-lane-tests-fc41.log`).

### 3.9 S6-07b — meminfo-writer loop

**Verdict:** REFUTE the trigger / patch PASS as cleanup.

The claimed crash needs a `/proc/meminfo` without swap lines. Real kernels never produce one:
- The swapless AWS host (kernel 7.0) and the live sys-net (kernel 6.18.64) both print `SwapTotal` and `SwapFree`.
- All six needed fields come before the only non-`kB` lines (`HugePages_*`), so the loop finishes before reaching them.

The unaligned 8-byte reads are pedantic undefined behaviour and harmless on x86-64.

**Patch:** the rewritten loop is correct. Lane's harness would not compile against Fedora's real `xs.h` under `-Werror` (an environment issue), so for this item only lane's host logs exist.

### 3.10 S6-13 — split-gpg2

**Verdict:** PASS / non-QSB / patch PASS. Every change holds up on review:
- `setkeydesc()` now runs only after an `OK` reply.
- The iterative `_parse_sexpr` behaves the same as before: depth over 20 is still rejected, malformed length prefixes still raise, and only the sibling recursion is gone.
- D-line chunking stays consistent with the byte-wise `escape_D`.
- The exporter pipe is closed and drained with `communicate()`.
- Dotted qube names are now accepted.

**Tests:** lane's test fails 5/5 on baseline and passes 5/5 on patched, on Fedora 41.

### 3.11 S6-14 — split-ssh

**Verdict:** PASS / non-QSB / patch PASS.

The root-side `install -d -o` and `rm -f` in `$HOME` are gone.

**Behaviour note:** the vault target must now be `@default` or a plain qube name. Anything like `@dispvm:` or `uuid:` is rejected.

**Tests:** lane's test fails 3/3 on baseline and passes 3/3 on patched, on Fedora 41.

### 3.12 S6-11 — snapd-helper

**Verdict:** PASS / non-QSB / patch PASS.
- Parallel instances now map correctly: `firefox_foo_123.snap` mounts at `/snap/firefox_foo/123`.
- Unasserted `x<N>` revisions are kept.
- `systemd-escape` unit naming is unchanged.

**Tests:** lane's test fails 2/2 on baseline and passes 2/2 on patched, on Fedora 41.

### 3.13 S6-08 — usb-proxy

**Verdict:** PASS / non-QSB / patch PASS (review only).

**The bug is real:** upstream `cleanup()` ends `qubesdb-rm` with a trailing `\`, so `qubesdb-write` becomes one of its arguments instead of running.

**Patch review**
- The bus ID check `^[0-9]+-[0-9]+(\.[0-9]+)*$` accepts real names such as `1-1` and `2-1.4.3`.
- `[[ ]]` is only used in the bash script `usb-export`.
- `sh -n`, `bash -n` and `py_compile` pass on both branches.

**Test limits:** lane's test could not be collected in my Fedora environment (missing core-admin dependencies). Upstream `qubesusbproxy/tests.py` gives identical results on baseline and patched (main 16 failed / 5 passed; r43 14 failed; the failures are environmental). There is no regression signal, but also no positive run by me (`logs/s6-08-usb-proxy.log`).

### 3.14 S6-12 — split-gpg

**Verdict:** PASS / non-QSB / patch PASS.
- `validate_utf8_char()` `case 0xF4` sets `tails_count = 2` but never `total_size = 4`. That rejects valid U+100000..U+10FFFF: a functional bug only.

**Tests:** the shell-wrapper test fails 2/2 on baseline and passes 2/2 on patched, on Fedora 41. The C multiplexer test was not re-run by me.

### 3.15 S6-16 — pdf-converter

**Verdict:** PASS / non-QSB / patch PASS.
- `shutil` is imported, and `shutil.move` fixes the EXDEV error when converting from `/tmp`.

**Tests**
- Lane's test fails 5/5 on baseline and passes 5/5 on patched, on Fedora 41.
- Upstream suite: 108 passed, 1 failed, 2 skipped, identical on baseline and patched, so the one failure is environmental.

### 3.16 S6-17 — img-converter

**Verdict:** PASS / non-QSB / patch PASS.
- `qimg-convert-client` uses argparse (`--progress`, `src`, `dst`), so the new `--` is handled correctly.

**Tests:** lane's test fails 2/2 on baseline and passes 2/2 on patched, on Fedora 41.

### 3.17 S6-06 — vchan-xen

**Verdict:** PASS / non-QSB / patch PASS.
- The new bounds still accept domain 0 (qrexec-agent's dom0 peer). They match `libvchan_client_init_async()`.
- The added `xs_rm` on the error path matches 11327b's cleanup.

**Test limit:** lane's harness was not re-run, because its xenstore stubs clash with Fedora's real `xen-devel` headers.

### 3.18 S6-10 — shutdown-idle

**Verdict:** PASS / non-QSB / patch PASS.
- Network watching now counts only `vif*` devices. A `None` from `poll()`, a duplicate `remove`, a transient `WindowError` and an already-finished future are all handled.

**Tests:** lane's test fails 2/2 on baseline and passes 2/2 on patched, on Fedora 41.

**Evidence for 3.10–3.18:** `logs/s6-apps-lane-tests-fc41.log`.

## 4. Surgical fixes (on top of the lane-s6 patches; all tested above)

These are review diffs, not commits for the tracker. Each is committed in my own clone only, on the branches named below.

### 4.1 S6-01 qfile-unpacker

**`main`** (branch `v-main-s6-fix` in `src/qubes-core-agent-linux`):

```diff
diff --git a/qubes-rpc/qfile-unpacker.c b/qubes-rpc/qfile-unpacker.c
index ba8f180c..11b79e5a 100644
--- a/qubes-rpc/qfile-unpacker.c
+++ b/qubes-rpc/qfile-unpacker.c
@@ -107,11 +107,15 @@ static bool is_valid_remote_domain(const char *name)
            strchr(name, '/') == NULL;
 }
 
-static bool is_mounted_same_dev(int parent_fd, uid_t expected_uid, uid_t caller_uid)
+static bool is_mounted_same_dev(int parent_fd, const char *name,
+                                uid_t expected_uid, uid_t caller_uid)
 {
     struct statx stx_self, stx_parent;
 
-    if (statx(AT_FDCWD, ".", AT_SYMLINK_NOFOLLOW,
+    /* Look the directory up by name from its parent, so that a bind mount
+     * stacked on it (even one made by this process) is seen; "." would still
+     * refer to the directory underneath such a mount. */
+    if (statx(parent_fd, name, AT_SYMLINK_NOFOLLOW,
               STATX_MNT_ID | STATX_UID | STATX_TYPE, &stx_self))
         gui_fatal("statx for directory failed");
 
@@ -228,6 +232,7 @@ int main(int argc, char ** argv)
     int incoming_dir_fd = -1;
     int incoming_dir_parent_fd = -1;
     bool free_incoming_dirs = false;
+    const char *incoming_dir_name = NULL;
     struct stat st_dir;
 
     if (incoming_dir == NULL) {
@@ -241,7 +246,7 @@ int main(int argc, char ** argv)
         }
         mkdir(incoming_dir_root, 0700);
         incoming_dir_parent_fd = open(incoming_dir_root,
-                                      O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
+                                      O_RDONLY | O_DIRECTORY | O_CLOEXEC);
         if (incoming_dir_parent_fd < 0)
             gui_fatal("Failed to open directory %s", incoming_dir_root);
         if (fstat(incoming_dir_parent_fd, &st_dir) < 0 ||
@@ -252,12 +257,17 @@ int main(int argc, char ** argv)
         if (asprintf(&incoming_dir, "%s/%s", incoming_dir_root, remote_domain) < 0)
             gui_fatal("Error allocating memory");
         free_incoming_dirs = true;
+        incoming_dir_name = remote_domain;
         mkdirat(incoming_dir_parent_fd, remote_domain, 0700);
         incoming_dir_fd = openat(incoming_dir_parent_fd, remote_domain,
                                  O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
         if (incoming_dir_fd < 0)
             gui_fatal("Failed to open directory %s", incoming_dir);
     } else {
+        const char *slash = strrchr(incoming_dir, '/');
+        incoming_dir_name = slash ? slash + 1 : incoming_dir;
+        if (!is_valid_remote_domain(incoming_dir_name))
+            gui_fatal("Invalid incoming directory %s", incoming_dir);
         incoming_dir_fd = open(incoming_dir,
                                O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
         if (incoming_dir_fd < 0)
@@ -277,7 +287,7 @@ int main(int argc, char ** argv)
         gui_fatal("Error chdir to %s", incoming_dir);
 
     if (flock(incoming_dir_fd, LOCK_EX | LOCK_NB) == 0) {
-        if (!is_mounted_same_dev(incoming_dir_parent_fd, uid, caller_uid)) {
+        if (!is_mounted_same_dev(incoming_dir_parent_fd, incoming_dir_name, uid, caller_uid)) {
             if (mount(".", ".", NULL, MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID, NULL) < 0)
                 gui_fatal("Failed to mount a directory %s", incoming_dir);
         }
@@ -291,14 +301,14 @@ int main(int argc, char ** argv)
             if (flock(incoming_dir_fd, LOCK_SH) < 0)
                 gui_fatal("Failed to acquire shared lock on directory %s", incoming_dir);
 
-            if (is_mounted_same_dev(incoming_dir_parent_fd, uid, caller_uid))
+            if (is_mounted_same_dev(incoming_dir_parent_fd, incoming_dir_name, uid, caller_uid))
                 break;
 
             if (flock(incoming_dir_fd, LOCK_UN) < 0)
                 gui_fatal("Failed to release lock on directory %s", incoming_dir);
 
             if (flock(incoming_dir_fd, LOCK_EX | LOCK_NB) == 0) {
-                if (!is_mounted_same_dev(incoming_dir_parent_fd, uid, caller_uid)) {
+                if (!is_mounted_same_dev(incoming_dir_parent_fd, incoming_dir_name, uid, caller_uid)) {
                     if (mount(".", ".", NULL, MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID, NULL) < 0)
                         gui_fatal("Failed to mount a directory %s", incoming_dir);
                 }
@@ -346,7 +356,7 @@ int main(int argc, char ** argv)
         gui_fatal("Failed to release lock on directory %s", incoming_dir);
 
     if (flock(incoming_dir_fd, LOCK_EX | LOCK_NB) == 0) {
-        if (is_mounted_same_dev(incoming_dir_parent_fd, uid, caller_uid)) {
+        if (is_mounted_same_dev(incoming_dir_parent_fd, incoming_dir_name, uid, caller_uid)) {
             if (umount2(".", MNT_DETACH | UMOUNT_NOFOLLOW) < 0)
                 gui_fatal("Cannot umount incoming directory");
         }
```

**`release4.3`** (branch `v-release4.3-s6-fix`):

```diff
diff --git a/qubes-rpc/qfile-unpacker.c b/qubes-rpc/qfile-unpacker.c
index ec54f655..2ca1dd8c 100644
--- a/qubes-rpc/qfile-unpacker.c
+++ b/qubes-rpc/qfile-unpacker.c
@@ -203,7 +203,7 @@ int main(int argc, char ** argv)
         }
         mkdir(incoming_dir_root, 0700);
         incoming_dir_parent_fd = open(incoming_dir_root,
-                                      O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
+                                      O_RDONLY | O_DIRECTORY | O_CLOEXEC);
         if (incoming_dir_parent_fd < 0)
             gui_fatal("Failed to open directory %s", incoming_dir_root);
         if (fstat(incoming_dir_parent_fd, &st_dir) < 0 ||
```

### 4.2 S6-03 qrexec-daemon (identical on `main` and `release4.3`; branches `v-*-s6-fix`)

```diff
diff --git a/daemon/qrexec-daemon.c b/daemon/qrexec-daemon.c
index 36a5bbb..9792ebb 100644
--- a/daemon/qrexec-daemon.c
+++ b/daemon/qrexec-daemon.c
@@ -1139,7 +1139,8 @@ static enum policy_response connect_daemon_socket(
         if (close(daemon_socket))
             abort();
     }
-    if (requested_source_domain && requested_source_domain[0] != '\0') {
+    if (requested_source_domain && requested_source_domain[0] != '\0' &&
+            strcmp(requested_source_domain, remote_domain_name) != 0) {
         LOG(ERROR, "Refusing fallback to qrexec-policy-exec when requested_source '%s' is set",
             requested_source_domain);
         return RESPONSE_MALFORMED;
```

### 4.3 S6-04 policy (identical on `main` and `release4.3`; branches `v-*-s6-fix2`, stacked on 4.2)

```diff
diff --git a/qrexec/tools/qrexec_policy_exec.py b/qrexec/tools/qrexec_policy_exec.py
index 006ad76..7f45738 100644
--- a/qrexec/tools/qrexec_policy_exec.py
+++ b/qrexec/tools/qrexec_policy_exec.py
@@ -211,7 +211,9 @@ class AgentAskResolution(parser.AskResolution):
 
     async def execute(self) -> str:
         domains = self.request.system_info["domains"]
-        guivm = _source_guivm(domains, self.request.source)
+        # A RemoteVM source has no GuiVM; keep upstream's fail-closed
+        # behaviour instead of asking on the relay qube's GuiVM.
+        guivm = domains.get(self.request.source, {}).get("guivm")
         if not guivm:
             log = logging.getLogger("policy")
             log.error(
```

### 4.4 S6-09 yubikey (optional, documentation only)

Put back the five NitroKey3 setup comment lines that the patch deleted from `bin/yk-auth` (the block starting `# put the output of the following command` and ending with the `nitropy nk3 secrets register` line). No code change.

## 5. Environment, evidence tiers and integrity notes

### Host
- `ssh aws` resolves to `<aws-lab-ip>`, instance **`<aws-ec2-id>`** (`m8i.4xlarge`, us-west-2).
- That is **not** the instance named in `AGENTS.md` (`<aws-ec2-id>` / `<aws-prev-lab-ip>`).
- The forbidden `<aws-ec2-id>` was never contacted.
- All work stayed inside this directory, plus four podman images: `localhost/verify-opus-s6-{fc41,fc44,fc41-qrexec,fc41-filecopy}`. Remove them with `podman rmi` when they are no longer needed.

### dom0 (read-only only)
- Transport: `scripts/dom0-exec-locked.sh` over `hvc1`. `dom0-ssh.sock` is absent.
- Commands run: `qvm-ls`, `rpm -q`, `qvm-features sys-net`, and `qvm-run --no-autostart -p` in sys-net (resolv.conf, NM config, services, nft set, `/proc/meminfo`).
- Observed versions:
  - `qubes-core-dom0-4.3.53-1.fc41`;
  - `qubes-core-qrexec-dom0-4.3.15-1.fc41`;
  - sys-net kernel `6.18.64-1.qubes.fc41`.
- `qubes-yubikey-dom0` is not installed.
- No updates were run and no VM was started or changed.
- **Package freshness against `latest + security-testing` is unverified.**

### Evidence tiers (do not mix them up)
| Item | Tier |
|---|---|
| S6-09 | Container-level PAM end to end (real RPM, PAM, OpenSSL, `pamtester`). **Not** a live dom0 test. |
| S6-02 | Source-bound, packet-level network-namespace test (real `firewall.py`, nft, kernel), plus read-only live sys-net state. **Not** a live Qubes leak PoC. |
| S6-01 | Container end to end with real setuid binaries. |
| S6-03 | Upstream socket suite against the real compiled daemon (`libvchan-socket`), plus lane's source-bound harness. |
| S6-04 | Unit level with real-shaped system info. |
| Others | Unit or source-bound re-runs on Fedora 41. |

**No item here is a live Qubes PoC.**

### Lane-s6 evidence gaps found
- `logs/s6-03-qrexec-daemon-r43-after.log` is cited but missing. Filled here: `logs/s6-03-lane-harness-v-release4.3-s6*.log`.
- S6-09 was tested on Ubuntu's OpenSSL 3.0.13, skipping `sg` and PAM.
- S6-02 used `nft -c` only.
- The S6-04 fixture does not match real qubesd output.
- Lane's regression runs never included the vchan-socket daemon tests, which is how the S6-03 regression slipped through.
- Lane's `findings.md` also claims "142/142" and "109/109" upstream passes. On Fedora 41 I get the counts in sections 3.2 and 3.15, identical on baseline and patched.

### Patch integrity
- All 21 files (25 commits) carry `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`.
- The secret-pattern scan is clean.
- SHA-256 of each lane patch file:

```
9557844e37f400d5b90bc5f4a6ac7d6a330f78d19c906052294c23a9eef440ff  qubes-app-linux-img-converter-main.patch
97a87ebd5765823dce9c0816798f17bb43a37bdd721cd8830b11bb96e0c8f0dc  qubes-app-linux-pdf-converter-main.patch
91dc1cb6e526409e0dfa4fd97f8e8beca958d7463454f581d0765e1c86e0606d  qubes-app-linux-snapd-helper-main.patch
5e357c32b2e154f8c61abdbf06ff85abe8cd9eea74c51ce05ed9bb2f49eabcc9  qubes-app-linux-split-gpg-main.patch
9106afac60a7b38fe1251cd70a0bbc22ae79515fba2fa8cedd4570ffd459e459  qubes-app-linux-split-gpg2-main.patch
5e6f574714412a776fef0aa277bff587d030f4436651e5b53942541b356145aa  qubes-app-linux-split-ssh-main.patch
8ce0e739818b6b48361e34aab29a7c58cd9f955636dabd3f9536f0535d40001a  qubes-app-linux-usb-proxy-main.patch
40b2c07301abfd3e0d8edba85423ad5538c635ac0911157c8fc40c42b53f10a1  qubes-app-linux-usb-proxy-r43.patch
91eb2feeda3c4e66403687c4706cf8f7552a46a175a33ee9a2cb6896df29e6c1  qubes-app-shutdown-idle-main.patch
21fd3e14233ce3de80dc74787b801f36016f654b7803cea22d1da2c239576b7f  qubes-app-u2f-main.patch
eb5cd39623519e626556c688dc2d27eb85d6d9a50ce195bb62850ba8bc9fef2d  qubes-app-yubikey-main.patch
8328e27fc974ce595a09579b396e37de68c322cc584ee0a470ef8002e6158f65  qubes-core-agent-linux-main.patch
76d766a742da3677fa110d7daa3979cdf8958709827ca52936c2a117f564a06a  qubes-core-agent-linux-r43.patch
897ac1c5261fb9d862f1ef46d009abf1739977d864cef244ef9336b6ec3acc06  qubes-core-qrexec-main.patch
2e5bc0fcfbf29f5f1cb3432fd3f737cc4dfbaa1e0b5d09730630f2287ed04ae4  qubes-core-qrexec-r43.patch
834efe430d4f12b72c98a7a467d9b50a1c255dabd5ab0c0c7855722dffa4e28f  qubes-core-qubesdb-main.patch
2efe2f22bbfbd50dfa15aa1fd827f5ee50d0faed2c543f1fb041949931367b73  qubes-core-qubesdb-r43.patch
bd1b5c0e6228ae724399fd1b162b4e7ceeeeb7fee189a8ac1e6ddaf0debe48eb  qubes-core-vchan-xen-main.patch
da2739191ab9cb5c7f3c5f80653b08973f18e39dd3f25c2a8b6dfa5c1e18aca7  qubes-core-vchan-xen-r43.patch
1653b4fa3ba7223acead0db78a3b37335973f252f92f4b9182cbe6bb0d19b54b  qubes-linux-utils-main.patch
87bde5408687ec6449d07fef7fb6656471fd87bf343c32e304f71576659f6d1c  qubes-linux-utils-r43.patch
```

### Not done (honest gaps)
- No live dom0 or VM PoCs.
- No upstream `gptfixer/test.sh` (needs loop devices).
- No positive run of the S6-08, S6-06 or S6-07b harnesses on Fedora (environment limits).
- No C multiplexer test for S6-12.
- No Fable or Gemini cross-family review.
