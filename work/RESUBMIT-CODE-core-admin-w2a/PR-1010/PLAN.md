# Plan: QubesOS/qubes-core-admin#1010 (our open PR): withdraw or revise

Recommendation: withdraw the PR (option C). The reasons follow, and the decision is recorded at the end.

The PR is "ext/admin: skip protected tags in tag-created-vm-with [bug:low]", head a25d39c9. It adds 10 lines to
`qubes/ext/admin.py` and 26 to its test file. On 14 Dec at 19:46 UTC a test merge onto main a9419362 had no
conflict, and the PR's only comment was from the coverage bot (sources file, last sections).

## Problem

A new qube can inherit protected tags from its creator's feature. The Admin API refuses a tag with a protected
prefix for every caller but dom0. Four prefixes are protected: the one that records the creator, and the ones
that name the interface qube, the audio qube and the relay qube. When a qube creates another qube, qubesd copies
the tags listed in the creator's `tag-created-vm-with` feature to the new qube. That copy has no such check, and
the qube that wrote the feature can differ from the creator.

## Who can write the feature, and who can create qubes

I read these sources on 14 Dec, all at their upstream branches. The excerpts are in the sources file.

- qubes-core-admin main a9419362: the restore policy file, the two include files, the policy generator and the
  scope of the Admin API methods named here.
- qubes-mgmt-salt-dom0-virtual-machines: the interface qube formula on main e0836d5 and release4.3 823040c, and
  the audio qube formula on main.
- qubes-core-admin-client main 1fa992e: the restore code (an earlier read of one of its files was at 38dc70d).
- Thirteen more repositories, listed in the sources file. I found no matching grant in them.

For each writer below, the policy lets the call through. The permission handler in qubesd then refuses four
other feature names, and this one passes.

| Writer other than dom0 | Writes on | Granted by |
|---|---|---|
| The restore disposable of a paranoid-mode restore | the qubes being restored | `85-admin-backup-restore.policy`, installed by default |
| An interface qube made by the Salt formula (opt-in) | itself and the qubes it displays | the formula's two lines in `include/admin-local-rwx` |

The lines of the audio qube formula that I quote (main) grant read calls only.

Creators other than dom0:

- The restore disposable, while it carries the tag `backup-restore-mgmt`.
- An interface qube whose pillar sets global `rwx`. That is the default for sys-gui, sys-gui-gpu and sys-gui-vnc.
  marmarek on that default (https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918): "it's
  just moving GUI to another qube, but give if full control over the system".
- A restored qube that a crafted backup left with `backup-restore-mgmt`. The restore client runs in the
  disposable. It tries to set each feature from the backup, and each tag outside the protected prefixes.
  Afterwards the restore wrapper in dom0 removes only `backup-restore-in-progress` from the restored qubes. I
  reported that as
  QubesOS/qubes-issues#11358. The proposed fixes are qubes-core-admin-client#543 and qubes-core-admin#1032. All
  three are open.

I found two configurations in which the writer and the creator can differ. I tested neither.

1. A crafted backup, restored in paranoid mode, sets the feature of a restored qube and leaves it the tag above.
   The user later starts that qube, and it creates qubes.
2. An interface qube without global permissions rewrites the feature of the restore disposable during a restore.
   The disposable must be one of the qubes it displays. One way to get there is the formula's opt-in
   `qvm.default-guivm` state, which makes the interface qube the default for new qubes.

## Is it a security issue

andrewdavidwong labelled QubesOS/qubes-issues#11317 `security` on 2 Dec, and the label is still there. I closed
that issue as not planned on 4 Dec. The PR title carries `bug`. The four grounds of a `sec` item, from the
evidence:

- Attacker: in configuration 1 a crafted backup. It controls the tags, features and content of the restored
  qube. In configuration 2 an interface qube without global permissions.
- Boundary: policies can grant access based on a tag. In the sources above, the formulas use `guivm-<name>` and
  `audiovm-<name>` tags as destinations. They give the named interface qube local `rwx` over the tagged qube, and
  the named audio qube read access to it. No policy there uses a `relayvm-` tag, and `created-by-` appears in one
  commented example. Two extensions also handle a `created-by-<name>` tag on the new qube. One copies the tags
  from the feature of the named qube. The GUI extension sets the GUI assignment when the `set-created-guivm`
  feature of the named qube names a qube.
- Precondition: configuration 1 needs a user who restores an untrusted backup in paranoid mode and later starts
  the restored qube. It depends on the restored qube keeping the management tag. Configuration 2 needs the
  opt-in formula with reduced global permissions, a restore in progress, and the restore disposable displayed
  by that interface qube.
- What was shown: in the end-to-end test of 12 Dec, a management qube had four protected tags in its feature,
  and qubesd copied them to the qube it created. I didn't demonstrate any additional access.

I also looked for what a protected tag would add for each attacker. In configuration 1 the crafted backup can
already put the unprotected tag `backup-restore-in-progress` into the feature. The qubes that the restored qube
creates then carry that tag. The restore policy lets the restored qube configure them for as long as the
restored qube keeps the management tag.

Configuration 2 has two cases. If the interface qube is the default for new qubes, it displays the qubes the
disposable creates and has local `rwx` over them anyway. If it is not, a `guivm-<name>` tag in the disposable's
feature gives it the formula's grants over qubes it doesn't display, local `rwx` among them, without changing
their GUI assignment. The same writer can already get that result another way: it can write the
`set-created-guivm` feature of the disposable, which the permission handler doesn't refuse, and the GUI
extension then assigns the created qubes to it. So in both cases the tag gives the writer nothing that its
write access to the disposable's features doesn't already give. I tested none of this.

So I keep `bug`, below the `security` label, for one reason: no additional access was demonstrated.
Configuration 1 is a security question of its own. #11358 and its two PRs carry it, and this plan adds nothing
to them.

## Should the change exist (qubes-code-quality C0)

- I found this by reading the code. I know of no user report.
- For creators other than dom0, the filter skips protected tags even when dom0 sets them. In the test, dom0 had
  set four protected tags in the management qube's feature (proof page), and the filter skipped all four with a
  warning.
- The paranoid restore itself relies on this copy. The wrapper in dom0 sets the disposable's feature to
  `backup-restore-in-progress`, and the restore policy lets the disposable configure only qubes with that tag.
  qubes-core-admin#1032 adds `backup-restore-` to the protected prefixes. With both PRs merged, the filter would
  skip that tag for the qubes the disposable creates, and the restore could not configure them. This holds
  only if #1032 lands as it is. I didn't run it.
- The inconsistency is real. The new qube in the "before" trace carried two `guivm-` tags.

## Owner of the state

The rule on who may write protected tags is in the permission handlers of `qubes/ext/admin.py`. They see the
caller. The tag handler applies the rule. The feature handler gets the feature name and, for Set, the value.
Today it checks only the name. The code on the PR head checks in `on_tag_add()`, which sees the creator and not
the writer. It also repeats the tag handler's condition (1 place on base, 2 on head).

## Options

A. Keep the code as it is. Rejected: it checks the creator, repeats the condition and skips tags that dom0
   configured.
B. The same check through one shared predicate. Rejected: it still checks the creator and still skips what dom0
   configured.
C. Withdraw. The patch, its test and the trace stay in our tracker.
D. Refuse a feature value that contains a protected tag when a caller other than dom0 sets it, with one rule
   shared by the two permission handlers. D rejects the whole value, including any ordinary tags in it, and
   leaves other features and separately restored tags alone. It preserves direct writes by dom0 and leaves
   stored values untouched. It would refuse the restore disposable and the interface qube, so it changes which
   feature values a restore can import. Not written. A maintainer who objects to closing has not asked for D
   by that.

## Trade-offs

- With A and B the creator needn't have written the value, and they cost compatibility with what dom0
  configured, the restore wrapper included.
- D has the right owner and preserves direct writes by dom0. I know of no user report of the problem it
  answers. In configuration 1 the restored qube would keep its creation rights. The proposed fixes for #11358
  address the retained management tag.
- C leaves main as it is, with the inconsistency, and avoids a review. It can be undone.

## Which option the maintainers would prefer

C. marmarek on qubes-devel (http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html): "Please
priority existing issues (things users reported as practical problems) over issues you (or your agent) find by
code analysis. Ofc this criteria does not apply to security issues if you find any." No additional access was
shown, so the exemption does not apply. marmarek on a minor PR of ours
(https://github.com/QubesOS/qubes-vmm-xen/pull/230#issuecomment-7637522476): "please do not open minor pull
request, as you are basically doing denial of service on our review".

History, as a record only. Commit 6f87f310 (2019) added the feature "to tag VMs created during paranoid mode
backup restore", where dom0 sets it. Three of the four prefixes became protected in 1f590d4d (September 2026).
Nothing shows that the missing check was a decision.

## What C needs (no code)

FACTS.md carries the facts for two texts: a closing comment and a regenerated PR body. A writer lane writes
both. Each text gets its own council round and its own check, `style-check --kind comment` or `--kind pr-body`,
with `--repo QubesOS/qubes-core-admin` and, for the body, the title.

The comment, in this order:

1. "I'm closing this."
2. The filter checks who creates the new qube, not who set the feature. So for a creator other than dom0 it
   also skips protected tags that dom0 puts into that creator's feature.
3. I found this by reading the code, and I know of no user report.
4. "I reproduced the tag inheritance, but I didn't demonstrate any additional access."

The comment leaves out the inventory above, #11358, the council and the traces. Its disclosure line takes its
steps and models from the lane and council records.

The body is written again from FACTS.md in the order of D2.1. It is not patched.

- First the behaviour, with no code name: a new qube can inherit protected tags from its creator's feature.
- Then the scope, in the first person and limited to what the test showed: "I kept `bug:low` because I didn't
  demonstrate any additional access." Then the cause and the change, with one limit in one short clause: for a
  creator other than dom0 the filter also skips protected tags that dom0 sets.
- One verification paragraph: where it ran, before and after, that a qube created by dom0 still got one
  ordinary and one protected tag from dom0's feature in both runs, and one proof link. The proof page shows no
  unit-test result, so the body names none. No host class, Xen version, head SHA, lint or coverage notes.
- The one short console excerpt, then the two folds with their raw-log links.
- Last the trailer lines: `Related to QubesOS/qubes-issues#11317` (the form D2.1 gives for a PR text), the
  `Models used:` line, and `Written with AI assistance.` The `Models used:` line names the models of the lanes
  that made and verified the PR, and the writer and council models of this rewrite.

Dropped from the body: both statements that the creator must be allowed to set the feature on itself (paragraphs
1 and 2; the creator needn't have that permission), the parenthesis with a bare issue number, the claim that the
branch merges with every open PR (nothing supports it), the label "consistency fix", and the paragraph about
release4.3. That paragraph is out of date: release4.3 (d092db8b) has the same four prefixes, and the commit
applies there (sources file, last section).

In the visible text, the excerpt and the folds, every lab name becomes a role name: the qube names, the policy
file name and the test tags that carry the lab prefix. The body says so in one clause. Package versions, hashes
and the committed proof URLs stay as captured.

The judge works in this order. First a fresh read of #1010 and of #11317. Then the body edit, in place. Then
one action that posts the comment and closes the PR, so maintainers get one notification. The close does not
wait for the body: if the body's check stalls, the judge closes with the comment.

The judge stops if a person has commented or reviewed since 14 Dec 19:46 UTC, or if the head, state, title or
body of #1010 or the state, labels or comments of #11317 differ from the lane's snapshot. The judge then reads
what changed, and the item goes back to a lane if it asks for something. No fixed wait applies. The judge posts
nothing on #11317, pushes nothing and leaves the commit on the PR as it is.

TRACKER-NOTES.md in the lane dir records the withdrawal, the patch, the inventory above, the interaction with
#1032 and option D. For D it lists the tests: the permission handler in `qubes/tests/ext_admin.py`
(`TC_50_Admin`: another caller refused, the restore disposable refused, an ordinary value, a mixed value, dom0
allowed) and the API path through `call_mgmt_func` in `qubes/tests/api_admin.py` (a refusal changes nothing and
saves nothing). It also records that the PR's commit keeps its tool co-author trailer, because nothing is pushed.

If a maintainer asks for the check, the item goes to an implementation lane for option D.

## Decision

C, withdraw, with one short closing comment and the PR body written again from FACTS.md.

Round 6 was the arbiter round that the process allows after four rounds. GPT 6.3 Astra and Claude Opus 5.5
found nothing blocking. Gemini 4 Neon marked two points as blocking, both corrections of statements in this
plan, and chose C like the other two. I followed the round: both corrections and the wording points are in the
text above, and no further round is run. The first correction changed the analysis of configuration 2 (the two
cases, and what `set-created-guivm` already allows). The second removed the unit-test claim, which the proof
page does not carry. Answers: /srv/lanes/council/RESUBMIT-w2a-PR1010/round-6/RESPONSES.md.
