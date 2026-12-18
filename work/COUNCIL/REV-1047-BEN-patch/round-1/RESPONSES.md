# RESPONSES, REV-1047-BEN-patch round 1 (critic GPT 6.3 Astra), by Claude Opus 5.5

`git diff --shortstat origin/main` before this round: 8 files changed, 311 insertions(+), 54 deletions(-).

## Blocking
1. New failure at "Cache PCI devices" (the handler reads vm.virt_mode before its AdminVM check; the getter raised
   AttributeError off Xen). Accepted as a defect; fixed in the owner, not by the suggested move.
   - Rejected: moving the removal of the PVH check into "Cache PCI devices". That commit's diff is the shape-reviewed
     rebase of ben's 47888e0f, kept separate from our fixes because ben asked on #855 (issuecomment 7781453270): "If you
     make modifications that reuse my commits, please make separate commits and don't squash with mine (at least at this
     initial stage), so we can see what differs." Folding our fix into it would hide exactly that difference.
   - Fixed in the owner (AdminVM.virt_mode): when the guest type can't be read, the property is empty ("") instead of
     raising. ben asked for the property so that code reading virt_mode of any qube works for dom0 (17 Dec: "Add that
     property to AdminVM."); raising recreated that failure whenever the mode is unknown. "" is the repository's
     sentinel for a str stateless property without a value (QubesVM.stubdom_uuid returns "" without a stubdom) and keeps
     the `-> str` type for the Admin API and mypy. The wire answer is unchanged ("default=True type=str "), qvm-prefs
     prints a blank line, and no mode is invented. The per-commit modules are re-run: "Cache PCI devices" must be back to
     its disclosed 4 failures.

## Non-blocking
- Property shape, docstring, read without cache or offline branch: kept. The docstring now also says the value is
  empty if the file can't be read (help text users see in qvm-prefs --help-properties).
- Tests: kept; the unavailable cases assert "" instead of a missing attribute. The verification fold separates mocked
  PVH coverage from the live results.
- Subjects and For: lines: kept; the vm/adminvm: prefix WARN is the repository's own prefix (14 commits in its log).
- Commit 1 first sentence: accepted: "Code that checks the virtualisation mode of a qube raises AttributeError for dom0,
  because AdminVM has no virt_mode property."
- Test commit message pronouns: accepted in substance: "Check that virt_mode of dom0 follows the kernel for PV and PVH.
  It is empty when the file can't be read, and setting it is refused."
