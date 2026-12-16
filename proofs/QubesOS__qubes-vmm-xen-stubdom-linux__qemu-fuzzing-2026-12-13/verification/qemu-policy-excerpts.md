# QEMU policy excerpts cited by qemu-fuzz (QEMU master 20c0565dea, v11.2.0-rc4)

Copied verbatim on 13 Dec 2026 from the git clone of https://gitlab.com/qemu-project/qemu used for
this lane (the clone was deleted from build-host-1 afterwards; the files are at the same paths in master).

## docs/system/security.rst, lines 86-91

```
* **assert** / **abort**. If triggering the code path requires kernel
  privileges (or root account access) in the guest, asserts/aborts in
  QEMU are a self inflicted denial of service. These will **not** be
  treated as security flaws, at most hardening bugs. If triggering the
  code path can be done by an unprivileged guest OS account, this
  **may** justify handling as a security bug.
```

The same file lists `xenfv` and `pc` among the machine types of the "virtualization use case", with
the guest untrusted.

## docs/devel/llm-usage.rst, "Prohibited use of AI"

```
The QEMU community is a collaboration between humans, not AI agent
façades. The following items MUST be written by humans:

- cover letters and commit messages

- responses to reviewer comments

- issue descriptions or comments

Light copy editing of human-written text with an AI is allowed.

An exception is made for defects detected by specialized tooling,
including fuzzers and LLM-assisted defect detection. Such issues must
be reviewed by a human before creation, must be created by a human and
communication with maintainers must be done by a human, but including
the verbatim tool output in the issue description is explicitly allowed.
```

Last change to the provenance policy: `d16faf691c 2026-05-27 docs/devel: relax policy on AI-generated contributions`.

## docs/devel/code-provenance.rst, lines 50-54

```
The name used with "Signed-off-by" does not need to be your legal name, nor
birth name, nor appear on any government ID. It is the identity you choose to
be known by in the community, but should not be anonymous, nor misrepresent
whom you are.
```
