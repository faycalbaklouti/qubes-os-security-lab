# Responses to council round 1

1. Accepted. The opening describes notes from this audit, not a maintainer
   verdict. The table and each note separate source inspection from runs.
2. Accepted. Name the Xen versions and distinguish B2's nested Qubes OS
   package test from the r43 source check. State which B3 effects were
   observed only under emulation or on a debug build. The page is a
   record, not a standalone test recipe.
3. Accepted for the new page. The opening points to the separate
   correction, and old records get exact links at the base commit.
   Editing those files to add back-links is a follow-up outside the
   explicitly requested single-file patch. The official Qubes OS
   tracker status and live-impact limit remain distinct from the
   correction about the source.
4. Accepted. Put an evidence-bound Xen or Qubes OS scope sentence next
   to each result. In particular, guest reach alone does not establish
   shared resource impact in the soft-reset case.
5. Accepted for layout and ordering. Add a topic/evidence table, with
   the nested and emulated results first. Leave a tracker-wide index
   change out of this patch so only the named page changes.

For the non-blocking points: keep source line numbers tied to the
declared snapshots and keep technical names out of the index. Use the
exact tracker path only in the line links. Record actual model families
and fallback names in the model table, with prose review attributed
there and no claim of human review. Run the requested rendering and
style gates. The revised plan uses plain titles and names the audit
directory. Do not use PR-specific testing folds on this tracker page.
