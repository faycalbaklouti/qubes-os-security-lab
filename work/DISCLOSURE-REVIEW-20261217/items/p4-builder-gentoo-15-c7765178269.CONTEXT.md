# Context: disclosure-only edit of a posted comment

The artifact is a comment we already posted (https://github.com/QubesOS/qubes-builder-gentoo/pull/15#issuecomment-7765178269). Only its last line, the AI disclosure sentence, changes. A maintainer answered the body later, so the body stays byte-identical; cuts elsewhere won't be applied, but report anything wrong or unclear.
before: Written with AI assistance (reply drafted by Claude Fable 5.1 and cut by GPT 6.3 Astra, change and tests by Claude Opus 5.5).
after:  Written with AI assistance (reply drafted by Claude Fable 5.1 and cut by GPT 6.3 Astra, gpg change and tests by Claude Opus 5.5, an earlier version reviewed by Gemini 4 Neon and the final gpg version by GPT 6.3 Astra).
Records: Gemini 4 Neon reviewed tree 3d495b3 (shape round 1, verdict shrink: a stage3 file name starting with a dash was read by gpg as an option); the author fixed it in tree b6937a1, which GPT 6.3 Astra reviewed (shape round 2, verdict ship) and which was pushed on 16 Dec. The PR has since moved to a `sqv` version, announced with its own disclosure in a later comment; this comment reports the gpg version.
