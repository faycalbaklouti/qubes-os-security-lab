<details><summary>Before: stock 1cb87db --file --sha256 with extra archive member from disposable</summary>

```text
=== arkenoi/qubes-dispvm-fetch#2 Live End-to-End Proof ===
Date (UTC): 2026-12-12T10:05:56Z
Host: bare-metal Qubes OS 4.3.2 dom0
Kernel: 6.18.64-1.qubes.fc41.x86_64
release                : 6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
Stock base SHA: 1cb87db8c9d99a9aa984a6075c7d78198fe61e3a (sha256: 222ce524cebe534ec92dd0156312a6117685a21269086e0ec43bb0a9b7f4d068)
PR #2 head SHA: 76afb7860b98b67553ed4c795ea07cd170785c23 (sha256: 36b256f4ede3b77123bad41d8208159df057fda2d33f884caf6a09c6925c7ee1)
git version 2.56.1
Server NetVM visible_ip: 10.137.0.48
20e08e97ebc5ff83ea96d439cd16a26031fb5fbb	HEAD
20e08e97ebc5ff83ea96d439cd16a26031fb5fbb	refs/heads/main
File URL: http://10.137.0.48:8000/artifact.txt (expected sha256: c58d5359713c9bcc7a26161918b2a584a06d7eb607def148acf278e9faedf851)
Git URL:  http://10.137.0.48:8000/sample.git

--- 1. BEFORE(stock 1cb87db8c9d99a9aa984a6075c7d78198fe61e3a): --file --sha256 from compromised disposable ---
Stock exit code: 0
qubes-dispvm-fetch: fetching (file) in a disposable from test-evldvm: http://10.137.0.48:8000/artifact.txt
qubes-dispvm-fetch: SHA-256 verified in dom0
qubes-dispvm-fetch: received 2 file(s), 102 bytes
/home/user/test-qdf-out/stock-attack/20261212-100720-artifact.txt
Files landed in dom0 under stock:
       82      4 drwxr-xr-x   3 user     user         4096 Dec 12 10:07 /home/user/test-qdf-out/stock-attack
       87      4 drwxr-xr-x   2 user     user         4096 Dec 12 10:07 /home/user/test-qdf-out/stock-attack/20261212-100720-artifact.txt
       88      4 -rw-r--r--   1 user     user           58 Dec 12 10:07 /home/user/test-qdf-out/stock-attack/20261212-100720-artifact.txt/artifact.txt
       89      4 -rw-r--r--   1 user     user           44 Dec 12 10:07 /home/user/test-qdf-out/stock-attack/20261212-100720-artifact.txt/planted-extra.txt
```

</details>

<details><summary>After: PR #2 (76afb78) rejects extra archive member before writing to dom0</summary>

```text
=== arkenoi/qubes-dispvm-fetch#2 Live End-to-End Proof ===
Date (UTC): 2026-12-12T10:05:56Z
Host: bare-metal Qubes OS 4.3.2 dom0
Kernel: 6.18.64-1.qubes.fc41.x86_64
release                : 6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
Stock base SHA: 1cb87db8c9d99a9aa984a6075c7d78198fe61e3a (sha256: 222ce524cebe534ec92dd0156312a6117685a21269086e0ec43bb0a9b7f4d068)
PR #2 head SHA: 76afb7860b98b67553ed4c795ea07cd170785c23 (sha256: 36b256f4ede3b77123bad41d8208159df057fda2d33f884caf6a09c6925c7ee1)
git version 2.56.1
Server NetVM visible_ip: 10.137.0.48
20e08e97ebc5ff83ea96d439cd16a26031fb5fbb	HEAD
20e08e97ebc5ff83ea96d439cd16a26031fb5fbb	refs/heads/main
File URL: http://10.137.0.48:8000/artifact.txt (expected sha256: c58d5359713c9bcc7a26161918b2a584a06d7eb607def148acf278e9faedf851)
Git URL:  http://10.137.0.48:8000/sample.git

--- 2. AFTER(PR #2 head 76afb7860b98b67553ed4c795ea07cd170785c23): --file --sha256 from compromised disposable ---
Patched exit code: 1
qubes-dispvm-fetch: fetching (file) in a disposable from test-evldvm: http://10.137.0.48:8000/artifact.txt
qubes-dispvm-fetch: REJECTED: unexpected archive entry in --file mode: planted-extra.txt
Files landed in dom0 under patched:
       83      4 drwxr-xr-x   2 user     user         4096 Dec 12 10:07 /home/user/test-qdf-out/patched-attack
```

</details>

<details><summary>Regression: clean disposable --file --sha256 and --git smart-HTTP clone</summary>

```text
--- 3. REGRESSION A(PR #2 head): clean disposable --file --sha256 ---
qubes-dispvm-fetch: fetching (file) in a disposable from test-clndvm: http://10.137.0.48:8000/artifact.txt
qubes-dispvm-fetch: SHA-256 verified in dom0
qubes-dispvm-fetch: received 1 file(s), 58 bytes
/home/user/test-qdf-out/patched-normal-file/20261212-100746-artifact.txt
c58d5359713c9bcc7a26161918b2a584a06d7eb607def148acf278e9faedf851  /home/user/test-qdf-out/patched-normal-file/20261212-100746-artifact.txt/artifact.txt

--- 4. REGRESSION B (PR #2 head): clean disposable multi-file --git clone ---

=== arkenoi/qubes-dispvm-fetch#2 Live --git Smart-HTTP Disposable Regression Proof ===
Date (UTC): 2026-12-12T12:10:59Z
Kernel: 6.18.64-1.qubes.fc41.x86_64 | Xen: 4.19.6
PR #2 head SHA: 76afb7860b98b67553ed4c795ea07cd170785c23 (sha256: 36b256f4ede3b77123bad41d8208159df057fda2d33f884caf6a09c6925c7ee1)
git version 2.47.3
--- Running patched qubes-dispvm-fetch --git --allow-http --dispvm test-gitdvm2 --dest test-gitdest2 http://127.0.0.1:18080/cgi-bin/git/upstream.git ---
/home/user/test-gitdest2/20261212-121153-upstream
--- Verifying fetched repository contents in dom0 /home/user/test-gitdest2/20261212-121153-upstream ---
total 12
drwxr-xr-x 2 user user 4096 Dec 12 12:11 .
drwxr-xr-x 3 user user 4096 Dec 12 12:11 ..
-rw-r--r-- 1 user user   31 Dec 12 12:11 README.md
hello from smart-http git repo
=== DISPVM-FETCH #2 --GIT REGRESSION COMPLETE ===
```

</details>
