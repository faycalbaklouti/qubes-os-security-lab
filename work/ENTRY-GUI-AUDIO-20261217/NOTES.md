# ENTRY-GUI-AUDIO-20261217 lane notes

model: claude-opus-5-5 (PI_MODEL, anthropic provider), lane host aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636
skills loaded: qubes-code-quality qubes-description-quality clear-human-communication 2026-12-17T19:03Z
guide read: qubes-gui-daemon qubes-gui-common qubes-app-linux-input-proxy qubes-gui-agent-linux 2026-12-17T19:03Z

## Work log (claude-opus-5-5)
- 19:05Z trees exported from /srv/qubes-lab/repos (origin/main and origin/release4.3) to aws2 scratch; xfwm4 4.18.0 tarball fetched, sha512 equal to qubes-desktop-linux-xfce4-xfwm4@4ff19c6.
- 19:38Z aws3, aws4, e2e1 (and the standing nested labs behind them) answered "Connection timed out"; the aws "dom0" alias failed (proxy script missing). Bare-metal perf2bm (R4.3.2, KSM off, idle, lock free) used for L1.
- 19:50Z-20:30Z six L1 runs and three debug runs on perf2bm under /root/e2e/LOCK (flock -o), START/END/NOTE lines in /root/e2e/SWAP.log. Runs 1-5 failed for test-harness reasons (UTF8 title matcher, locked screen, shim file emptied by qubesadmin's "& exit" for os=Windows qubes); run 6 reproduced L1.
- Side effects: debug run 2 typed one line plus Return into the locked screen's unlock dialog (one failed unlock attempt; faillock shows no record). Runs 4-6 unlocked the session with loginctl and locked it again. During the 29 s hold of run 6 another lane's qubes (e2e-eu17v-*) were running; noted in SWAP.log at 20:31Z.
- Cleanup: 0 e2e-ega-* qubes left (20:30:06Z); /root/e2e/ENTRY-GUI-AUDIO-20261217 on perf2bm removed after copying logs; screen locked; boot_id unchanged.
- Duplicate of tracker work found during review: pacat connect_disconnect_rec_stream_locked state-callback direction (fixed in patches/verified/baremetal-and-community-20261211/02-qubes-gui-daemon-pacat-all-fixes.diff).
- GitHub: 5 anonymous search API calls, no rate-limit error.
