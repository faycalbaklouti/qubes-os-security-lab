# U33-F09: `xennet` leaves upper 48 bits of `NDIS_NET_BUFFER_LIST_8021Q_INFO` uninitialized

In `src/xennet/receiver.c:291-298` (`__ReceiverReceivePacket`), `NDIS_NET_BUFFER_LIST_8021Q_INFO Ieee8021QInfo` is declared uninitialized on the kernel stack. `UNPACK_TAG_CONTROL_INFORMATION` populates only the low 16-bit `TagHeader` bitfields (`UserPriority`, `CanonicalFormatId`, `VlanId`), leaving the upper 48 bits of the 64-bit `Value` field as uninitialized kernel stack bytes before storing `Ieee8021QInfo.Value` into `NET_BUFFER_LIST_INFO(..., Ieee8021QNetBufferListInfo)` for priority-tagged 802.1p (VLAN 0) frames.

- **Affected versions:** Qubes Windows Tools 4.3.0-1 (`xennet` pin `cea857289225`, `:243`) and upstream `xenbits/pvdrivers/win/xennet` `master` (`8df80054cfb4`, `:293`).
- **Threat-model classification:** `bug:low` (defense-in-depth kernel stack hygiene; `tracker-only`).
- **Evidence tier:** Source verification on pin + upstream `8df80054cfb4`, clean EWDK release compilation (`xennet.sys`), and live bare-metal 802.1p priority-tagged VLAN-0 frame delivery under Driver Verifier.
- **Fix:** Initialize `Ieee8021QInfo.Value = NULL;` before unpacking (`patches/rfc-xennet/0001-xennet-Zero-Ieee8021QInfo-before-unpacking-802.1Q-ta.patch`, authored by `anthropic/claude-fable-5-2`).
