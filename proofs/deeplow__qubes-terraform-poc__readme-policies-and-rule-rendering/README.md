# qubes-terraform-poc: the README policies are refused, and a newline in a rule field becomes a second rule

The minimal qrexec policy in the README of [deeplow/qubes-terraform-poc](https://github.com/deeplow/qubes-terraform-poc) doesn't parse. Its rules have no `allow`, so qrexec's parser stops at `invalid action: target=dom0`. The broader policy in the README puts the rules for the created qubes into the include for global services, and dom0 then refuses to create a qube. Both fail closed: the provider can't do anything with them.

The provider also turns a newline in a rule field of its policy resource into a second rule, and its own check accepts the result. The rule fields come from the Terraform configuration that the administrator writes, so this is a hardening note. None of it is a security issue. The [audit notes](../../docs/audits/exp-u52-2026-12-14.md) give the verdict.

## Setup

| Item | Value |
|---|---|
| Provider | audited at `5f8494db405619ee27033ce0dfba2eeaa8fd92e5`, the commit that deeplow/qubes-mgmt-tool-parity pins, and at `master` `20808638111d3c1d216fccf4eb79fbbb28297b28`, still the head on 16 December 2026; the logs don't record which checkout ran |
| Qubes OS | 4.3.2 on bare metal, `qubes-core-dom0` 4.3.53-1, `qubes-core-qrexec-dom0` 4.3.15-1, on 14 December 2026 |
| KSM | off (`ksm_run=0`); no result here depends on memory or timing |
| Qubes | `tf-mgmt`, the management qube that runs the provider, and `tf-vm1`, the qube it creates |

## Results

| Check | Result | Log |
|---|---|---|
| The README's minimal policy, parsed offline with qrexec's parser | `PolicySyntaxError: ...30-qubes-tf.policy:1: invalid action: target=dom0` | 1 |
| The README's broader policy, then a create from `tf-mgmt` | `QubesDaemonAccessError Service call error: Request refused` | 1 |
| A create with a working scoped policy | `CREATED tf-vm1 via QubesVmAdapter!`, and its state read back | 2 |
| What `tf-mgmt` sees | `VISIBLE DOMAINS: ['dom0', 'tf-vm1']` | 2 |
| Changing a global property without a grant for it | `QubesPropertyAccessError Failed to access 'default_template' property` | 2 |
| A newline in the `action` field of a rule | two rules rendered, and the provider's check accepted them | 2 |
| Delete through the provider | refused at `admin.vm.Kill`, which the test policy didn't grant | 2 |

The rendered policy of the newline test, from log 2:

```text
qubes.Ping	*	work	vault	allow
qubes.VMShell	*	work	dom0	allow
```

The second line came from the text after the newline. The provider checks policies with qrexec's parser, which accepted both lines. The [rule renderer][render-rule] joins the fields with tabs and doesn't check them for line breaks.

The first attempt at a create, in log 1, stopped at an `ImportError` in the test setup, not at the policy.

## Read from the code, not run

- For a template from a local RPM file, the provider [always passes `--nogpgcheck`][tf-origin] to qvm-template.
- For a template from a repository, it passes an empty UpdateVM, so the management qube downloads the template itself.
- The resources for policies and global properties need the Admin API calls that replace policy files and set global properties. Whoever grants them gives the management qube control of dom0. The README doesn't say so.

## The tag on the created qube

Log 2 also shows the management qube adding the tag `backup-restore-mgmt` to the qube it created. This comes from Qubes OS itself, not from the provider. A fix is proposed in [QubesOS/qubes-core-admin#1032](https://github.com/QubesOS/qubes-core-admin/pull/1032), open on 16 December 2026, and [its proof](../QubesOS__qubes-core-admin__protect-backup-restore-tags/README.md) covers the tag.

## Not shown

- Log 2 doesn't include the policy it ran with.
- The first pass also wrote that a create with tags fails without `admin.vm.tag.Get`, but no log line shows that.

## Files

| File | Content |
|---|---|
| [logs/1-readme-policies.log](logs/1-readme-policies.log) | the two README policies and the failed first create |
| [logs/2-provider-run.log](logs/2-provider-run.log) | create, read, scope, the newline test, the tag and the refused delete |

## Names and edits

The logs replace the unique names of the run with `tf-mgmt` and `tf-vm1`, and the host name with `<bare-metal-host>`. A label in log 2 that named an internal record of this audit now says `related tag finding`. Nothing else was changed.

Labels such as `EXPECTED DENIAL` and `CONFIRMED:` were printed by the test script. The output follows them, on the same line or the next.

[render-rule]: https://github.com/deeplow/qubes-terraform-poc/blob/20808638111d3c1d216fccf4eb79fbbb28297b28/qubes_provider/utils/policy.py#L46-L61
[tf-origin]: https://github.com/deeplow/qubes-terraform-poc/blob/20808638111d3c1d216fccf4eb79fbbb28297b28/qubes_provider/utils/qubes_adapter.py#L403-L409

Models used: test runs by Gemini 4 Neon, verification by Gemini 4 Neon, review by Claude Opus 5.5, page by Claude Opus 5.5.

Written with AI assistance.
