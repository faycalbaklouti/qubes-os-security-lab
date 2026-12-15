Qubes can stop getting the time when the clock qube accepts time requests and never answers them. Each request then keeps a `qrexec-client` process in dom0, and `qvm-sync-clock` in dom0 never finishes. Once enough requests are held, other qubes don't get the time even after the clock qube answers again. The clock qube is sys-net by default.

`qubes.GetDate` in dom0 and `qvm-sync-clock` wait for that client without a time limit. Both now kill it if it hasn't exited after 20 seconds, print one line and exit 1. The 20 seconds leave room for the 10-second connection timeout of `qrexec-client` itself, and a normal answer took about 0.5 s in every run. `qvm-sync-clock` also waits for the client to exit before it reads the date, so on a timeout it leaves the dom0 clock unchanged.

So a call fails if it hasn't ended after 20 seconds, even when the clock qube sent a date first. The calling qube still gets that date with exit 1, and `qvm-sync-clock` doesn't use it. A clock qube that sends more than a pipe buffer after its date now hits this limit too, where `qvm-sync-clock` used to take the date. Requests that wait at the same time still aren't limited in number. QubesOS/qubes-core-admin-linux#253 raises the dom0 limit that they run into.

I tested it on Qubes OS 4.3.2 with stock `qubes-core-dom0` 4.3.53 and the same version with the commit, in runs of stock, with the commit and stock again ([test record](PROOF_URL)):

| The clock qube accepts the call and never answers | Stock 4.3.53 | With the commit |
|---|---|---|
| One call from a qube | waits until the caller gives up at 90 s; its `qrexec-client` stays in dom0 | exit 1 after 20 s; nothing left in dom0 |
| `qvm-sync-clock` in dom0 | still running after 45 s | "ClockVM test-clock timed out, aborting!", exit 1 after 20 s |
| 36 calls while the clock qube is silent for 30 s, then 24 more 55 s after the first | 29 clients in dom0 at 28 and 54 s; none of the 24 later calls gets the time (two runs) | no client in dom0 at 28 and 54 s; 20 of the 24 later calls get the time |

With a working clock qube, 13 to 22 of 24 calls at once got the time on stock on this test system, so 20 of 24 is a normal result here. On bare metal, such bursts with the commit stayed within the range of the stock runs. Normal answers, the clock correction by `qvm-sync-clock`, and an unset, halted or paused clock qube work as on stock. I didn't run a real suspend and resume, after which every qube asks for the time at once. The bursts stand in for it. The two new unit tests fail with the scripts from `main` and pass with the commit. Qubes OS 4.3 has the same scripts, and the commit cherry-picks onto `release4.3` without a conflict.
