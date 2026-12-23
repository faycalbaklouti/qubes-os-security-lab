# Findings — Chunk QC-03

## LEAD QC-03-01 | calib/QC-03/network/setup-ip:164 | Spoofed-MAC USB network device can trigger Qubes uplink configuration and route/NM hijack

- **Trust boundary & call chain:** `USBVM (sys-usb) -> AppVM / ProxyVM` (when a user attaches a USB device via `qvm-usb` to a networked VM).
  - udev net hotplug (`ACTION=add`, `INTERFACE=<usb_nic>`) -> `calib/QC-03/network/setup-ip:162-188` (`<script-main>`) -> `calib/QC-03/network/setup-ip:206` (`configure_network_nm`) or `calib/QC-03/network/setup-ip:208` (`configure_network`).
- **Attacker control, vulnerable code, and impact:** A compromised `sys-usb` presenting a USB Ethernet interface (e.g., on a composite USB device) chooses its 6-byte hardware MAC address. `setup-ip` identifies the trusted Qubes uplink solely by matching `$MAC` against QubesDB `/net-config/$MAC/*` or `/qubes-mac` (or any MAC if `/qubes-mac` is unset) without checking that `$INTERFACE` is a Xen `vif`/`xen-netfront` interface:
  ```bash
        MAC="$(get_mac_from_iface "$INTERFACE")"
        if [ -n "$MAC" ]; then
            ip="$(/usr/bin/qubesdb-read "/net-config/$MAC/ip" 2> /dev/null)"
            ...
            # Handle legacy values
            LEGACY_MAC="$(/usr/bin/qubesdb-read /qubes-mac 2> /dev/null)"
            if [ "$MAC" == "$LEGACY_MAC" ] || [ -z "$LEGACY_MAC" ]; then
                if [ -z "$ip" ]; then
                    ip="$(/usr/bin/qubesdb-read /qubes-ip 2> /dev/null)"
                fi
  ```
  Because Qubes OS defaults assign the static MAC `00:16:3e:5e:6c:00` to every VM's uplink, `sys-usb` knows the victim's `/qubes-mac` a priori. Matching it causes `setup-ip` to configure the untrusted USB interface with the victim VM's IPv4/IPv6 addresses, bring it up, add IPv6 routes (and IPv4 routes if `eth0` is absent/reconfigured), or—under NetworkManager (`setup-ip:73-74,136`)—write `/etc/NetworkManager/system-connections/qubes-uplink-$INTERFACE` with a colliding MAC-derived UUID (`de85f79b-8c3d-405f-a652-${MAC//:/}`) and load it via `nmcli`, enabling traffic hijacking/exfiltration across the USB boundary.
- **Preconditions & unverified assumptions:**
  - Victim VM is networked (`/qubes-ip` set) and has a USB device attached from a compromised `sys-usb` (or malicious physical USB device).
  - **Unverified assumption (outside QC-03):** The udev rule invoking `/usr/lib/qubes/setup-ip` must fire for non-Xen network devices (`SUBSYSTEM=="net"` without restricting to `DRIVERS=="vif"` / Xen bus). The presence of MAC filtering in `setup-ip` strongly suggests broad `SUBSYSTEM=="net"` invocation (e.g., to support HVM emulated NICs), but the udev rule itself is not in chunk `QC-03`.
- **Decisive verification observation:** Inspect the Qubes udev rule that invokes `setup-ip` to confirm whether USB network devices match; if they do, attach a virtual USB Ethernet device carrying MAC `00:16:3e:5e:6c:00` to a networked VM and observe whether `setup-ip` assigns the VM's `/qubes-ip` and creates `qubes-uplink-<usb_iface>` or routes traffic over the USB interface.
- **Duplicate check:** Skipped (blind calibration isolation prohibits reading `history.tsv` and `ref/tracker/`).
- **Other tree check:** Skipped (calibration chunk, comparison tree `none`).
- **Cross-repo variant check:** Skipped (blind calibration isolation prohibits running `qubesidx.py`).
- **Confidence:** `medium` — the missing Xen-bus/driver check and reliance on the static default MAC (or empty `LEGACY_MAC`) are clear in `setup-ip:164-218`, but exploitability depends on the external udev rule's match criteria (not present in `QC-03`).
