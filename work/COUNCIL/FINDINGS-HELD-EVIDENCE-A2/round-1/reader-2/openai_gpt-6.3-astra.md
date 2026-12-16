1. Enabling `harden-network-interfaces` leaves two IPv6 header limits at their kernel defaults. The proposed patch makes the service apply both limits, but the patched package hasn't been tested in a live net qube.

2. Users who enable the optional service get less hardening than the configuration promises. The net qube still accepts IPv6 packets addressed to itself with Hop-by-Hop or Destination Options headers. No security impact was demonstrated, and forwarded traffic wasn't tested.

3. The patch corrects the misspelled kernel setting and adds both settings to the prefixes passed to `systemd-sysctl`.

4. The existing filters select per-interface settings and skip both system-wide limits. Adding explicit prefixes lets the service apply the intended settings without applying the entire optional file.

5. Do we still want system-wide limits in a service that otherwise configures individual interfaces? I'd want a live test with the patched package, including ordinary IPv6 connectivity, forwarded traffic and multicast listener reports. I'd also ask what “no separate verification” means given the later bare-metal observation.

6. I would have skimmed these sentences:

   > Commit 42560df (January 2022) added the two lines, applied to the whole system.

   > Commit cae4590 (October 2022) moved them into the optional file behind the prefix filter.

   > The misspelling dates from the first commit, so `max_hbh_length` was never set.

   > No result here depends on timing or memory accounting.

   > Models used: the network qube audit of 12 December ran in seven sessions on Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon and Kimi K3.1 Pro.

   > The patch dates from its last session, run by Claude Opus 5.5.

   > The later template audit, whose record lists its models, made the Debian rerun.

   > Text by Claude Opus 5.5, text review by GPT 6.3 Astra.

   > Written with AI assistance.

7. Yes, to distinguish what was verified on a live system from what was tested in isolation. There's no “Testing and verification” fold in this rendering. The visible results and “Not tested” section already make that distinction clear.
