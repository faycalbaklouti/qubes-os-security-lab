# Summary — Chunk QC-03

- **Chunk:** `QC-03` (`calib`, class G, 472 lines across `calib/QC-03/network/vif-route-qubes`, `calib/QC-03/network/qubes-iptables`, `calib/QC-03/network/setup-ip`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `high`)

## Function Counts
- **Total functions:** 9
- **clean:** 8
- **lead:** 1
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence
- **high (0):** none
- **medium (1):**
  - `LEAD QC-03-01` (`calib/QC-03/network/setup-ip:164`): Spoofed-MAC USB network device can trigger Qubes uplink configuration and route/NetworkManager hijack (depends on external udev rule scope outside `QC-03`).
- **low (0):** none
