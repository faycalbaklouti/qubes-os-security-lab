# Lane notes RESUBMIT-V3-v4l2loopback-v4l2loopback

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-16T05:59Z
guide read: v4l2loopback 2026-12-16T05:59Z (no references/repos/v4l2loopback.md exists in the code skill or in STYLE-*/repos on the lab host; repository conventions taken from its CI: .github/workflows/lint.yml (make clang-format, git diff --exit-code), kmod-compatibility-checks.yml (build against distro kernel headers), codespell.yml)
model of this session: claude-opus-5-5 (PI_MODEL)

Owner: vidioc_qbuf(), V4L2_BUF_TYPE_VIDEO_OUTPUT case, the only place a user-supplied bytesused is stored for an output buffer.
Existing helper: kernel min(); write() already bounds count by dev->buffer_size, which init_buffers() sets as every buffer's length.
Siblings: write() clamps count to buffer_size (line ~2531); the fixed-sizeimage branch of QBUF clamps to sizeimage; read() trusts b->bytesused (line 2504).
Places this patch changes: vidioc_qbuf() else branch, one statement.
Duplication: "clamp of stored bytesused": 2 places on base (sizeimage branch, write()), 2 on head plus the else branch; no new helper or loop. min(...bytesused...): 0 on base, 1 on head.
Changed non-test lines: 2 insertions, 1 deletion.
Build: ubuntu:24.04 container, headers 6.8.0-155-generic, origin/main 1023148 and pr685 1df4bfc both build, no compiler warnings beyond the stock "compiler differs" note; make clang-format + git diff clean on both (build.log).

Commit subject: 61 chars failed style-check's fallback 60-char limit (no v4l2loopback entry in repo_style.json); shortened to 57. Round-1 plan council: see RESPONSES.md there.
