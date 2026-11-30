# The test lab: a real Qubes OS 4.3.2 running on a cloud server

Everything labelled "live" in this repository was run on this lab. This page says what it is, what it can show, and what it cannot.

## What it is

| | |
|---|---|
| **Qubes version** | Qubes OS 4.3.2, installed from the official `Qubes-R4.3.2-x86_64.iso` after checking its PGP signature |
| **Updates** | dom0 and the `fedora-44-xfce` template were updated from the `current` and `security-testing` repositories before the live tests |
| **Host** | One AWS `m8i.8xlarge` instance in `eu-central-1`: 32 virtual CPUs (Intel Xeon 6975P-C), 128 GiB RAM, 300 GB disk |
| **How Qubes runs on it** | As a virtual machine under QEMU/KVM with nested virtualisation, so Xen runs inside KVM. 16 virtual CPUs and 32 GiB RAM are given to Qubes. |
| **Access** | SSH restricted by the cloud firewall. The Qubes screen is reachable only through an SSH tunnel. |

Versions after the update, from the trace headers and the lab's update log:

| Where | Package |
|---|---|
| dom0 | `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-gui-dom0-4.3.18-1.fc41`, `qubes-db-dom0-4.3.3-1.fc41`, `xen-runtime-4.19.6-6.fc41` |
| `fedora-44-xfce` template | `qubes-core-agent-networking-4.3.48-1.fc44`, `qubes-gui-agent-4.3.21-1.fc44`, `nftables-1.1.6-2.fc44`, `qubes-gpg-split-2.0.87-1.fc44` |

Qubes present: `sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`, `personal`, `work`, `untrusted`, `vault`, `anon-whonix`, and the default templates. The list is at the end of [`traces/01`](../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt).

## How tests are run

- Qubes was installed unattended with a Kickstart file.
- dom0 has a text console attached to the host. A small script sends a command to dom0 over that console and reads back the output and exit code.
- Commands inside qubes are run from dom0 with `qvm-run`.
- Packet captures are taken with `tcpdump` inside `sys-net`.

The scripts are in [`scripts/`](../scripts/):

| Script | Purpose |
|---|---|
| `prep-qubes-iso.sh` | Fetch and prepare the installer image |
| `install-qubes-vm.sh` | Unattended installation into a virtual disk |
| `boot-qubes-vm.sh` | Start the installed system under QEMU/KVM |
| `dom0-exec.py` | Run one command in dom0 over the console |
| `screendump.py` | Take a screenshot of the Qubes display |
| `run-static-analysis.sh` | Run static analysis over the cloned Qubes source repositories |

The scripts use fixed paths under `/srv/qubes-lab` and are published to show how the lab was built. They are not a turnkey installer.

## What the lab can and cannot show

**It can show** how Qubes software behaves: firewall rules, packet forwarding, dom0 services, inter-qube calls. The firewall leak and the dom0 memory-manager error were shown this way.

**It cannot show:**

- **Anything about CPU side channels.** Xen runs nested inside KVM on one Intel server CPU, and the lab's installer profile boots Xen with `spec-ctrl=no`, which turns Xen's speculative-execution protections off. That setting belongs to the lab only; it is not what Qubes ships. The Xen findings in [`audit/tcb/`](../audit/tcb/README.md) therefore come from reading source, not from this lab.
- **AMD behaviour, or real laptop hardware** such as Wi-Fi cards, USB controllers, suspend and graphics passthrough.
- **Real network conditions.** `sys-net` uses QEMU's built-in user-mode network. All traffic leaves with the address `10.0.2.15`, and ping replies do not come back, which is why a ping test prints "blocked" even when the requests left.

Most findings in this repository were proven with test builds of the source code on the lab host, not on the running Qubes system. Each advisory states which kind of proof it has.
