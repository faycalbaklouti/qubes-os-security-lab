# Council round 1 responses

No cuts were applied and no reader points blocked. The staged diff is
unchanged from the council input.

1. Writer routes and firewall code: the reader compared against a
   different snapshot. The scripts in the requested live checkout have
   the listed Opus probes, prose-writer routing, and optional `boto3`.
   The live writer guard checks whether a lane is a prose writer. It
   does not contain the retired model ID.
2. Clone inventory: the synced manifest contains 263 entries, including
   four names outside the live 259-clone directory. The two requested
   inventories cover every clone in that directory. The supplemental
   list has a header, two fields per entry, and a separate `linux-next`
   entry. `linux-next` is a real directory under `forks/`, not a
   symlink, in the current layout. No restore was run.
3. Older references and duplicate numbering: correct observations,
   outside the requested edits. They are unchanged.
4. Operational details: the gate still sleeps 180 seconds between probe
   cycles. The firewall loop still has a 120-second period and adds a
   single-address `/32` rule for SSH. The draft summarizes the changed
   routing and provider ownership; it does not claim those timings
   changed. Treat the missing details as an editing trade-off to revisit
   before publication, not as a separate runtime finding.
5. Firewall scope: the helper can update all configured OVH entries.
   "Both" refers to its two firewall backends in this setup, not a count
   of OVH hosts. No confidential firewall inventory was read or copied.

The cut's cleanup-file list and model identifiers are explicit
requirements. Its shorter routing, firewall, and inventory wording is
optional; the reader understood the current text and the diff remains
the exact reviewed version. The state-file paths and restart reminder
serve the runbook, and the independent review condition is required.
A PR testing fold does not apply to a staged documentation diff.
