# Media in GitHub issues and PRs: what was checked (12 Dec 2026)

Why: the user asked for media that opens where the reviewer already is, in open formats, and noted that a real
video (pause, seek, full screen) is better for review than any animated image. These are the GitHub facts the media
rule in `AGENTS.md` and the skills rests on. Checked through the REST API (attachment uploads to our tracker and the
Markdown renderer with a repository context); nothing was posted.

| Markdown in an issue, PR or comment | What GitHub renders |
|---|---|
| bare `https://github.com/user-attachments/assets/<uuid>` of an MP4 or WebM, alone in its paragraph | `<video controls muted>` player, titled with the file name |
| the same URL uploaded to our tracker, rendered in the context of QubesOS/qubes-issues, Whonix/kloak, mirage/qubes-mirage-firewall, v4l2loopback/v4l2loopback | the same player |
| `![](video attachment URL)` | `<img>`, a broken image |
| a video attachment URL inside a sentence | plain link |
| `<video src="https://github.com/<owner>/<repo>/raw/...mp4">` | stripped |
| bare raw/LFS repository video URL | plain link; the file is served as `application/octet-stream`, so it downloads |
| `![](PNG or WebP attachment URL)` | image |
| bare image attachment URL | plain link |
| README files with a bare video attachment URL (4 public repositories, readme API) | `<video>` player |

Other facts:
- Upload: `POST https://uploads.github.com/user-attachments/assets?name=<file>&content_type=<type>&repository_id=<id>`
  with a token that can push to that repository (`gh ... --attach` uses the same path and also needs push access).
  We upload to the tracker (repository id 1477071836) with `gh_attach.py`, and use the URL anywhere.
- Limits (GitHub docs): videos 10 MB on free plans, images 10 MB. Listed video types: `.mp4`, `.mov`, `.webm`.
  GitHub recommends H.264 for compatibility; WebM/VP9 plays in Chrome, Edge, Firefox, Safari 16+ and iOS 17.4+
  (caniuse), and rendered fine here. AV1 plays on Apple devices only with a hardware decoder.
- Attachments are served with range support (HTTP 206) and the right type (`video/webm`, `video/mp4`, `image/webp`).
- An upload not yet used in public content answers 404 to a logged-out direct request; one used in a public README
  answers 200 `video/mp4`. Mails therefore link the issue, PR or proof page that shows the video.
- github.com's Content-Security-Policy `media-src` allows only GitHub's own user-content hosts, so a video from any
  other host can't play inline either.
- In `mode: markdown` without a repository the API renders the attachment as a link; real issue, PR, comment and
  README rendering uses the player.
