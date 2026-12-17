#!/srv/lanes/venv-render/bin/python
"""Render a Markdown file the way GitHub shows it on a repository page, screenshot it, and check it.

Usage:
  render_md.py FILE.md [--repo-root DIR] [--out DIR] [--tiles light|all|none]
  render_md.py FILE.md --check [--repo-root DIR] [--repo-url URL]
  render_md.py --selftest
"""
from __future__ import annotations

import argparse
import html
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from dataclasses import dataclass, field
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit

from markdown_it import MarkdownIt
from mdit_py_plugins.gfm import gfm_plugin
from pygments import lex
from pygments.lexers import get_lexer_by_name
from pygments.token import Comment, Generic, Keyword, Literal, Name, Number, Operator, String
from pygments.util import ClassNotFound

TOOLS = Path(__file__).resolve().parent
VENDOR = TOOLS / "vendor"
os.environ.setdefault("PLAYWRIGHT_BROWSERS_PATH", "/srv/lanes/venv-render/ms-playwright")
os.environ.setdefault("FONTCONFIG_FILE", str(VENDOR / "fonts.conf"))

DESKTOP, PHONE = 1280, 390
CONTENT_WIDTH = {"readme": 838, "blob": 861}
SHOT_CAP = 16000
TILE = 4000

ALLOWED_TAGS = set(
    "h1 h2 h3 h4 h5 h6 h7 h8 br b i strong em a pre code img tt div ins del sup sub p ol ul table thead "
    "tbody tfoot blockquote dl dt dd kbd q samp var hr ruby rt rp li tr td th s strike summary details "
    "caption figure figcaption abbr bdo cite dfn mark small span time wbr picture source".split()
)
TAGFILTER = set("title textarea style xmp iframe noembed noframes script plaintext".split())
ALLOWED_ATTRS = set(
    "abbr accept accept-charset accesskey action align alt aria-describedby aria-hidden aria-label "
    "aria-labelledby axis border cellpadding cellspacing char charoff charset checked clear cols colspan "
    "color compact coords datetime dir disabled enctype for frame headers height hreflang hspace id ismap "
    "label lang maxlength media method multiple name nohref noshade nowrap open progress prompt readonly "
    "rel rev role rows rowspan rules scope selected shape size span start summary tabindex target title "
    "type usemap valign value vspace width itemprop".split()
)
TAG_ATTRS = {
    "a": {"href"},
    "img": {"src", "longdesc", "loading"},
    "div": {"itemscope", "itemtype"},
    "blockquote": {"cite"},
    "del": {"cite"},
    "ins": {"cite"},
    "q": {"cite"},
    "source": {"srcset"},
}
URL_ATTRS = {"href", "src", "longdesc", "cite", "srcset"}
SAFE_SCHEMES = {"http", "https", "mailto", ""}

PL_CLASSES = [
    (Comment, "pl-c"),
    (String.Escape, "pl-cce"),
    (String.Regex, "pl-sr"),
    (String.Interpol, "pl-pse"),
    (String, "pl-s"),
    (Number, "pl-c1"),
    (Keyword.Constant, "pl-c1"),
    (Keyword.Type, "pl-k"),
    (Keyword, "pl-k"),
    (Operator.Word, "pl-k"),
    (Operator, "pl-k"),
    (Name.Builtin.Pseudo, "pl-smi"),
    (Name.Builtin, "pl-c1"),
    (Name.Function, "pl-en"),
    (Name.Class, "pl-en"),
    (Name.Decorator, "pl-en"),
    (Name.Tag, "pl-ent"),
    (Name.Attribute, "pl-e"),
    (Name.Variable, "pl-smi"),
    (Name.Constant, "pl-c1"),
    (Name.Entity, "pl-c1"),
    (Generic.Inserted, "pl-mi1"),
    (Generic.Deleted, "pl-md"),
    (Generic.Heading, "pl-mh"),
    (Generic.Subheading, "pl-mh"),
    (Generic.Prompt, "pl-c1"),
    (Generic.Strong, "pl-mb"),
    (Generic.Emph, "pl-mi"),
    (Literal, "pl-c1"),
]
PLAIN_LANGS = {"text", "txt", "plain", "plaintext", "none"}
ALERT_ICONS = {"NOTE": "info", "TIP": "light-bulb", "IMPORTANT": "report", "WARNING": "alert", "CAUTION": "stop"}
VIDEO_RE = re.compile(r"^https://github\.com/user-attachments/assets/[0-9a-f-]{36}$")


def octicon(name: str, extra_class: str = "") -> str:
    svg = (VENDOR / "octicons" / f"{name}-16.svg").read_text().strip()
    cls = f"octicon octicon-{name} {extra_class}".strip()
    return svg.replace("<svg ", f'<svg class="{cls}" aria-hidden="true" ', 1)


def github_slug(text: str) -> str:
    return re.sub(r"[^\w\- ]", "", text.strip().lower()).replace(" ", "-")


def inline_text(token) -> str:
    parts = []
    for child in token.children or []:
        if child.type in ("text", "code_inline"):
            parts.append(child.content)
        elif child.type in ("softbreak", "hardbreak"):
            parts.append(" ")
    return "".join(parts)


def highlight(code: str, lang: str) -> str | None:
    if lang.lower() in PLAIN_LANGS:
        return None
    try:
        lexer = get_lexer_by_name(lang.lower(), stripnl=False, ensurenl=False)
    except ClassNotFound:
        return None
    out = []
    for ttype, value in lex(code, lexer):
        cls = next((c for t, c in PL_CLASSES if ttype in t), None)
        value = html.escape(value, quote=False)
        out.append(f'<span class="{cls}">{value}</span>' if cls and value.strip() else value)
    return "".join(out)


@dataclass
class Doc:
    path: Path
    repo_root: Path
    src: str = ""
    tokens: list = field(default_factory=list)
    anchors: set = field(default_factory=set)
    env: dict = field(default_factory=dict)

    def resolve(self, url: str) -> str:
        parts = urlsplit(url)
        if parts.scheme or parts.netloc or not parts.path:
            return url
        target = self.local_target(parts.path)
        suffix = ("?" + parts.query if parts.query else "") + ("#" + parts.fragment if parts.fragment else "")
        return target.as_uri() + suffix

    def local_target(self, path: str) -> Path:
        path = unquote(path)
        base = self.repo_root if path.startswith("/") else self.path.parent
        return Path(os.path.normpath(base / path.lstrip("/")))


class Sanitizer(HTMLParser):
    """Filter raw HTML like GitHub: allow-listed tags and attributes, GFM tag filter, safe URL schemes."""

    def __init__(self, resolve, collect=None):
        super().__init__(convert_charrefs=False)
        self.resolve = resolve
        self.collect = collect
        self.out: list[str] = []
        self.filtered: str | None = None

    def emit_tag(self, tag, attrs, close):
        if self.collect is not None:
            self.collect.append((tag, dict(attrs)))
        if tag in TAGFILTER:
            self.out.append(html.escape(self.get_starttag_text() or "", quote=False))
            if not close:
                self.filtered = tag
            return
        if tag not in ALLOWED_TAGS:
            return
        kept = []
        for name, value in attrs:
            if name not in ALLOWED_ATTRS and name not in TAG_ATTRS.get(tag, ()):
                continue
            if name in URL_ATTRS and value is not None:
                scheme = urlsplit(value.strip()).scheme.lower()
                if scheme not in SAFE_SCHEMES:
                    continue
                if name in ("href", "src", "srcset"):
                    value = self.resolve(value.strip())
            kept.append(name if value is None else f'{name}="{html.escape(value)}"')
        self.out.append(f"<{tag}{''.join(' ' + a for a in kept)}{' /' if close else ''}>")

    def handle_starttag(self, tag, attrs):
        if self.filtered:
            self.out.append(html.escape(self.get_starttag_text() or "", quote=False))
            return
        self.emit_tag(tag, attrs, False)

    def handle_startendtag(self, tag, attrs):
        self.emit_tag(tag, attrs, True)

    def handle_endtag(self, tag):
        if self.filtered or tag in TAGFILTER:
            self.out.append(f"&lt;/{tag}&gt;")
            if tag == self.filtered:
                self.filtered = None
        elif tag in ALLOWED_TAGS:
            self.out.append(f"</{tag}>")

    def handle_data(self, data):
        self.out.append(html.escape(data, quote=False) if self.filtered else data)

    def handle_entityref(self, name):
        self.out.append(f"&{name};")

    def handle_charref(self, name):
        self.out.append(f"&#{name};")

    def unknown_decl(self, data):
        pass

    def run(self, fragment: str) -> str:
        self.feed(fragment)
        self.close()
        return "".join(self.out)


def html_tags(fragment: str) -> list[tuple[str, dict]]:
    tags: list = []
    Sanitizer(lambda u: u, tags).run(fragment)
    return tags


def core_github(state):
    """Heading slugs (deduplicated like GitHub) and bare user-attachments URLs turned into video players."""
    seen: dict[str, int] = {}
    anchors = state.env.setdefault("anchors", set())
    tokens = state.tokens
    for i, tok in enumerate(tokens):
        if tok.type == "heading_open":
            text = inline_text(tokens[i + 1])
            base = github_slug(text)
            n = seen.get(base, 0)
            seen[base] = n + 1
            slug = base if n == 0 else f"{base}-{n}"
            tok.meta.update(slug=slug, text=text)
            anchors.add(slug)
        elif tok.type in ("html_block", "inline"):
            fragments = [tok.content] if tok.type == "html_block" else [c.content for c in tok.children or [] if c.type == "html_inline"]
            for frag in fragments:
                for _, attrs in html_tags(frag):
                    for key in ("id", "name"):
                        if attrs.get(key):
                            anchors.add(attrs[key])
        if tok.type == "paragraph_open" and i + 2 < len(tokens):
            kids = tokens[i + 1].children or []
            if len(kids) == 3 and kids[0].type == "link_open" and kids[2].type == "link_close":
                href = kids[0].attrGet("href") or ""
                if VIDEO_RE.match(href) and kids[1].content == href:
                    tok.meta["video"] = href


def build_md() -> MarkdownIt:
    md = MarkdownIt("commonmark", {"html": True}).use(gfm_plugin)
    md.core.ruler.push("github", core_github)
    rules = md.add_render_rule

    def doc(env) -> Doc:
        return env["doc"]

    def heading_open(self, tokens, idx, options, env):
        tag = tokens[idx].tag
        return f'<div class="markdown-heading" dir="auto"><{tag} tabindex="-1" class="heading-element" dir="auto">'

    def heading_close(self, tokens, idx, options, env):
        open_tok = tokens[idx - 2]
        slug = html.escape(open_tok.meta["slug"])
        label = html.escape(open_tok.meta["text"])
        return (
            f'</{tokens[idx].tag}><a id="{slug}" class="anchor" aria-label="Permalink: {label}" href="#{slug}">'
            f'{octicon("link")}</a></div>\n'
        )

    def paragraph_open(self, tokens, idx, options, env):
        if "video" in tokens[idx].meta:
            return ""
        return '<p dir="auto">' if not tokens[idx].hidden else ""

    def paragraph_close(self, tokens, idx, options, env):
        if "video" in tokens[idx - 2].meta:
            return ""
        return "</p>\n" if not tokens[idx].hidden else ""

    def inline(self, tokens, idx, options, env):
        if idx > 0 and "video" in tokens[idx - 1].meta:
            url = html.escape(tokens[idx - 1].meta["video"])
            name = url.rsplit("/", 1)[-1]
            return (
                '<details open class="gh-video"><summary>' + octicon("link") + f" {name}</summary>"
                f'<video src="{url}" controls muted style="max-height:640px; min-height:200px"></video></details>\n'
            )
        return self.renderInline(tokens[idx].children, options, env)

    def link_open(self, tokens, idx, options, env):
        tok = tokens[idx]
        href = tok.attrGet("href") or ""
        attrs = f' href="{html.escape(doc(env).resolve(href))}"'
        if tok.attrGet("title"):
            attrs += f' title="{html.escape(tok.attrGet("title"))}"'
        return f"<a{attrs}>"

    def image(self, tokens, idx, options, env):
        tok = tokens[idx]
        src = doc(env).resolve(tok.attrGet("src") or "")
        alt = html.escape(self.renderInlineAsText(tok.children, options, env))
        title = f' title="{html.escape(tok.attrGet("title"))}"' if tok.attrGet("title") else ""
        img = f'<img src="{html.escape(src)}" alt="{alt}"{title} style="max-width: 100%;">'
        depth = 0
        for prev in tokens[:idx]:
            depth += {"link_open": 1, "link_close": -1}.get(prev.type, 0)
        if depth > 0:
            return img
        return f'<a target="_blank" rel="noopener noreferrer" href="{html.escape(src)}">{img}</a>'

    def raw_html(self, tokens, idx, options, env):
        return Sanitizer(doc(env).resolve).run(tokens[idx].content)

    def fence(self, tokens, idx, options, env):
        tok = tokens[idx]
        lang = tok.info.strip().split()[0] if tok.info.strip() else ""
        code = tok.content[:-1] if tok.content.endswith("\n") else tok.content
        highlighted = highlight(code, lang) if lang else None
        if highlighted is not None:
            return (
                f'<div class="highlight highlight-source-{html.escape(lang.lower())} notranslate position-relative '
                f'overflow-auto" dir="auto"><pre>{highlighted}</pre></div>\n'
            )
        lang_attr = f' lang="{html.escape(lang)}"' if lang else ""
        return (
            '<div class="snippet-clipboard-content notranslate position-relative overflow-auto">'
            f'<pre{lang_attr} class="notranslate"><code>{html.escape(code, quote=False)}</code></pre></div>\n'
        )

    def table_open(self, tokens, idx, options, env):
        line = tokens[idx].map[0] + 1 if tokens[idx].map else 0
        return f'<markdown-accessiblity-table><table data-line="{line}">\n'

    def table_close(self, tokens, idx, options, env):
        return "</table>\n</markdown-accessiblity-table>\n"

    def alert_title_open(self, tokens, idx, options, env):
        kind = tokens[idx - 1].meta.get("kind", "NOTE")
        return f'<p class="markdown-alert-title" dir="auto">{octicon(ALERT_ICONS.get(kind, "info"), "mr-2")}'

    def footnote_caption(self, tokens, idx, options, env):
        return str(tokens[idx].meta["id"] + 1)

    def footnote_ref(self, tokens, idx, options, env):
        n = self.rules["footnote_caption"](tokens, idx, options, env)
        return f'<sup><a href="#fn-{n}" id="fnref-{n}" data-footnote-ref="" aria-describedby="footnote-label">{n}</a></sup>'

    def footnote_block_open(self, tokens, idx, options, env):
        return '<section data-footnotes="" class="footnotes"><h2 id="footnote-label" class="sr-only" dir="auto">Footnotes</h2>\n<ol>\n'

    def footnote_open(self, tokens, idx, options, env):
        return f'<li id="fn-{tokens[idx].meta["id"] + 1}">'

    def footnote_anchor(self, tokens, idx, options, env):
        n = tokens[idx].meta["id"] + 1
        return f' <a href="#fnref-{n}" data-footnote-backref="" aria-label="Back to reference {n}" class="data-footnote-backref">\u21a9</a>'

    for name, fn in [
        ("heading_open", heading_open), ("heading_close", heading_close),
        ("paragraph_open", paragraph_open), ("paragraph_close", paragraph_close), ("inline", inline),
        ("link_open", link_open), ("image", image), ("html_block", raw_html), ("html_inline", raw_html),
        ("fence", fence), ("code_block", fence), ("table_open", table_open), ("table_close", table_close),
        ("alert_title_open", alert_title_open), ("footnote_caption", footnote_caption),
        ("footnote_ref", footnote_ref), ("footnote_block_open", footnote_block_open),
        ("footnote_open", footnote_open), ("footnote_anchor", footnote_anchor),
    ]:
        rules(name, fn)
    return md


MD = build_md()
_ANCHOR_CACHE: dict[Path, set] = {}


def parse(path: Path, repo_root: Path) -> Doc:
    d = Doc(path=path, repo_root=repo_root, src=path.read_text(encoding="utf-8", errors="replace"))
    d.env = {"doc": d}
    d.tokens = MD.parse(d.src, d.env)
    d.anchors = d.env.get("anchors", set())
    _ANCHOR_CACHE[path] = d.anchors
    return d


def anchors_of(path: Path, repo_root: Path) -> set:
    if path not in _ANCHOR_CACHE:
        parse(path, repo_root)
    return _ANCHOR_CACHE[path]


PAGE_CSS = """
body { margin: 0; background: #ffffff; font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", "Noto Sans", Helvetica, Arial, sans-serif; }
.frame { max-width: %(frame)dpx; margin: 24px auto; }
.file-box { border: 1px solid #d1d9e0; border-radius: 6px; }
.file-header { padding: 8px 16px; font-size: 14px; font-weight: 600; color: #1f2328; border-bottom: 1px solid #d1d9e0; background: #f6f8fa; border-radius: 6px 6px 0 0; }
.file-box > article { padding: 32px; }
.markdown-body a:not(.anchor) { text-decoration: underline; text-underline-offset: .2rem; }
.markdown-body .markdown-heading { position: relative; }
.markdown-body .markdown-heading .anchor { position: absolute; top: 50%%; left: -28px; float: none; margin: 0; padding: 4px; transform: translateY(-50%%); }
.markdown-body .markdown-heading .anchor .octicon-link { visibility: hidden; vertical-align: middle; }
.markdown-body .markdown-heading:hover .anchor .octicon-link { visibility: visible; }
.markdown-body .sr-only { position: absolute; width: 1px; height: 1px; padding: 0; margin: -1px; overflow: hidden; clip: rect(0,0,0,0); border: 0; }
.markdown-body details.gh-video { border: 1px solid #d1d9e0; border-radius: 6px; margin-bottom: 16px; }
.markdown-body details.gh-video summary { padding: 8px 16px; font-size: 14px; }
.markdown-body details.gh-video video { display: block; width: 100%%; background: #000; border-top: 1px solid #d1d9e0; }
@media (prefers-color-scheme: dark) {
  body { background: #0d1117; }
  .file-box, .file-header, .markdown-body details.gh-video, .markdown-body details.gh-video video { border-color: #3d444d; }
  .file-header { background: #151b23; color: #f0f6fc; }
}
@media (max-width: 767px) {
  .frame { margin: 16px; }
  .file-box > article { padding: 16px; }
}
"""


def page_html(d: Doc, layout: str) -> str:
    body = MD.renderer.render(d.tokens, MD.options, d.env)
    light = (VENDOR / "github-markdown-light.css").read_text()
    dark = (VENDOR / "github-markdown-dark.css").read_text()
    rel = d.path.relative_to(d.repo_root) if d.path.is_relative_to(d.repo_root) else d.path.name
    css = PAGE_CSS % {"frame": CONTENT_WIDTH[layout] + 66}
    return (
        '<!DOCTYPE html>\n<html lang="en"><head><meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width, initial-scale=1">'
        f"<title>{html.escape(str(rel))}</title>\n"
        f'<style media="(prefers-color-scheme: light)">{light}</style>\n'
        f'<style media="(prefers-color-scheme: dark)">{dark}</style>\n'
        f"<style>{css}</style></head>\n<body><div class=\"frame\"><div class=\"file-box\">"
        f'<div class="file-header">{html.escape(str(rel))}</div>'
        f'<article class="markdown-body entry-content container-lg" itemprop="text">\n{body}</article>'
        "</div></div></body></html>\n"
    )


def default_repo_root(path: Path) -> Path:
    try:
        top = subprocess.run(["git", "-C", str(path.parent), "rev-parse", "--show-toplevel"],
                             capture_output=True, text=True, check=True).stdout.strip()
        return Path(top)
    except (subprocess.CalledProcessError, FileNotFoundError):
        return path.parent


def default_repo_url(repo_root: Path) -> str | None:
    try:
        url = subprocess.run(["git", "-C", str(repo_root), "remote", "get-url", "origin"],
                             capture_output=True, text=True, check=True).stdout.strip()
    except (subprocess.CalledProcessError, FileNotFoundError):
        return None
    m = re.match(r"(?:https://github\.com/|git@github\.com:)([^/]+/[^/]+?)(?:\.git)?$", url)
    return f"https://github.com/{m.group(1)}" if m else None


def open_page(browser, uri: str, width: int, scheme: str):
    ctx = browser.new_context(viewport={"width": width, "height": 900}, color_scheme=scheme, device_scale_factor=1)
    page = ctx.new_page()
    page.goto(uri, wait_until="domcontentloaded", timeout=60000)
    slow = False
    try:
        page.wait_for_load_state("load", timeout=15000)
    except Exception:
        slow = True
    page.evaluate("document.fonts.ready.then(() => true)")
    return ctx, page, slow


def shoot(page, path: Path, tiles_dir: Path | None) -> dict:
    width = page.viewport_size["width"]
    height = page.evaluate("Math.ceil(document.querySelector('.frame').getBoundingClientRect().bottom + scrollY + 24)")
    info = {"file": path.name, "page_height": height, "truncated": height > SHOT_CAP, "tiles": []}
    page.screenshot(path=str(path), full_page=True, clip={"x": 0, "y": 0, "width": width, "height": min(height, SHOT_CAP)})
    if tiles_dir is not None and height > SHOT_CAP:
        tiles_dir.mkdir(exist_ok=True)
        for n, y in enumerate(range(0, height, TILE), 1):
            tile = tiles_dir / f"{path.stem}-{n:03d}.png"
            page.set_viewport_size({"width": width, "height": min(TILE, height - y)})
            page.evaluate(f"window.scrollTo(0, {y})")
            page.screenshot(path=str(tile))
            info["tiles"].append(f"tiles/{tile.name}")
    return info


def render(path: Path, repo_root: Path, out: Path, tiles: str, layout: str | None) -> dict:
    from playwright.sync_api import sync_playwright

    t0 = time.monotonic()
    d = parse(path, repo_root)
    layout = layout or ("readme" if path.name.lower() == "readme.md" and path.parent == repo_root else "blob")
    out.mkdir(parents=True, exist_ok=True)
    (out / "page.html").write_text(page_html(d, layout), encoding="utf-8")
    t_html = time.monotonic() - t0
    uri = (out / "page.html").resolve().as_uri()
    variants = [
        ("desktop-light", DESKTOP, "light", False),
        ("desktop-dark", DESKTOP, "dark", False),
        ("phone-light", PHONE, "light", False),
        ("phone-dark", PHONE, "dark", False),
        ("desktop-light-details-open", DESKTOP, "light", True),
    ]
    manifest = {"source": str(path), "layout": layout, "content_width": CONTENT_WIDTH[layout], "shots": [], "slow_images": False}
    with sync_playwright() as p:
        browser = p.chromium.launch()
        for name, width, scheme, open_details in variants:
            ctx, page, slow = open_page(browser, uri, width, scheme)
            manifest["slow_images"] |= slow
            if open_details:
                page.evaluate("document.querySelectorAll('details').forEach(d => d.open = true)")
            want_tiles = tiles == "all" or (tiles == "light" and scheme == "light")
            manifest["shots"].append(shoot(page, out / f"{name}.png", out / "tiles" if want_tiles else None))
            ctx.close()
        browser.close()
    manifest["seconds"] = {"html": round(t_html, 2), "total": round(time.monotonic() - t0, 2)}
    (out / "manifest.json").write_text(json.dumps(manifest, indent=1))
    return manifest


@dataclass
class Finding:
    level: str
    line: int
    message: str


def find_line(d: Doc, token_map, needle: str) -> int:
    if not token_map:
        return 0
    lines = d.src.splitlines()
    for n in range(token_map[0], min(token_map[1], len(lines))):
        if needle and needle in lines[n]:
            return n + 1
    return token_map[0] + 1


def check_link(d: Doc, url: str, line: int, repo_url: str | None, findings: list):
    url = url.strip()
    parts = urlsplit(url)
    if repo_url and url.startswith(repo_url + "/"):
        m = re.match(r"(?:blob|tree|raw)/(?:main|master|HEAD)/(.+)", url[len(repo_url) + 1:].split("#")[0].split("?")[0])
        if m and not (d.repo_root / unquote(m.group(1))).exists():
            findings.append(Finding("ERROR", line, f"link to this repository's default branch points at a missing path: {url}"))
        return
    if parts.scheme or parts.netloc:
        return
    if not parts.path:
        frag = unquote(parts.fragment)
        if frag and frag not in d.anchors and frag.lower() not in d.anchors:
            findings.append(Finding("ERROR", line, f"missing anchor #{parts.fragment} in this file"))
        return
    target = d.local_target(parts.path)
    if not target.is_relative_to(d.repo_root):
        findings.append(Finding("ERROR", line, f"link leaves the repository root: {url}"))
        return
    if not target.exists():
        findings.append(Finding("ERROR", line, f"broken relative link: {url} (no {target.relative_to(d.repo_root)})"))
        return
    if parts.fragment and target.is_file() and target.suffix.lower() in (".md", ".markdown"):
        frag = unquote(parts.fragment)
        anchors = anchors_of(target, d.repo_root)
        if frag not in anchors and frag.lower() not in anchors:
            findings.append(Finding("ERROR", line, f"missing anchor #{parts.fragment} in {target.relative_to(d.repo_root)}"))


def wide_tables(d: Doc) -> list[Finding]:
    from playwright.sync_api import sync_playwright

    layout = "readme" if d.path.name.lower() == "readme.md" and d.path.parent == d.repo_root else "blob"
    with tempfile.TemporaryDirectory(dir="/srv/lanes/tools") as tmp:
        page_file = Path(tmp) / "page.html"
        page_file.write_text(page_html(d, layout), encoding="utf-8")
        with sync_playwright() as p:
            browser = p.chromium.launch()
            page = browser.new_page(viewport={"width": DESKTOP, "height": 900})
            page.goto(page_file.as_uri(), wait_until="domcontentloaded", timeout=60000)
            rows = page.evaluate(
                "[...document.querySelectorAll('table[data-line]')].filter(t => t.scrollWidth > t.clientWidth + 1)"
                ".map(t => [+t.dataset.line, t.scrollWidth, t.clientWidth])"
            )
            browser.close()
    return [Finding("ERROR", line, f"table is {sw}px wide but the desktop view is {cw}px, so it scrolls sideways")
            for line, sw, cw in rows]


def check(path: Path, repo_root: Path, repo_url: str | None) -> list[Finding]:
    d = parse(path, repo_root)
    findings: list[Finding] = []
    prev_level = 0
    lines = d.src.splitlines()
    has_table = False
    for i, tok in enumerate(d.tokens):
        if tok.type == "heading_open":
            level = int(tok.tag[1])
            if prev_level and level > prev_level + 1:
                findings.append(Finding("WARN", tok.map[0] + 1, f"heading skips a level (h{prev_level} to h{level})"))
            prev_level = level
        elif tok.type == "fence" and not tok.info.strip():
            findings.append(Finding("WARN", tok.map[0] + 1, "code block has no language (use ```text for plain output)"))
        elif tok.type == "code_block":
            findings.append(Finding("WARN", tok.map[0] + 1, "indented code block has no language; use a fenced block with one"))
        elif tok.type == "table_open":
            has_table = True
            start, end = tok.map
            longest = max(range(start, end), key=lambda n: len(lines[n]))
            if len(lines[longest]) > 400:
                findings.append(Finding("WARN", longest + 1, f"table row is {len(lines[longest])} characters long; hard to read and review"))
            cell_text = " ".join(lines[start:end])
            run = max(re.findall(r"[^\s|]+", cell_text) or [""], key=len)
            if len(run) > 60:
                findings.append(Finding("WARN", start + 1, f"table cell has a {len(run)}-character unbreakable run ({run[:40]}...), forcing sideways scroll on phones"))
        elif tok.type == "html_block":
            for tag, attrs in html_tags(tok.content):
                inspect_html_tag(d, tag, attrs, find_line(d, tok.map, attrs.get("src") or attrs.get("href") or f"<{tag}"), repo_url, findings)
        elif tok.type == "inline":
            for child in tok.children or []:
                if child.type == "link_open":
                    href = child.attrGet("href") or ""
                    check_link(d, href, find_line(d, tok.map, href), repo_url, findings)
                elif child.type == "image":
                    src = child.attrGet("src") or ""
                    line = find_line(d, tok.map, src)
                    if not child.content.strip():
                        findings.append(Finding("ERROR", line, f"image has no alt text: {src}"))
                    check_link(d, src, line, repo_url, findings)
                elif child.type == "html_inline":
                    for tag, attrs in html_tags(child.content):
                        inspect_html_tag(d, tag, attrs, find_line(d, tok.map, attrs.get("src") or attrs.get("href") or f"<{tag}"), repo_url, findings)
    if has_table:
        findings.extend(wide_tables(d))
    return sorted(findings, key=lambda f: (f.line, f.level))


def inspect_html_tag(d: Doc, tag: str, attrs: dict, line: int, repo_url: str | None, findings: list):
    if tag == "img":
        if not (attrs.get("alt") or "").strip():
            findings.append(Finding("ERROR", line, f"<img> has no alt text: {attrs.get('src', '')}"))
        if attrs.get("src"):
            check_link(d, attrs["src"], line, repo_url, findings)
    elif tag == "a" and attrs.get("href"):
        check_link(d, attrs["href"], line, repo_url, findings)


SELFTEST_MD = """# Self-test

Intro with a [relative link](docs/target.md#second-part), an [in-page link](#the-table) and `inline code`.

## The table

| Step | Result |
|---|---:|
| before | **fails** |
| after | passes |

<details>
<summary>Full trace</summary>

```sh
echo "hidden until opened"
```

</details>

```python
def answer():
    return 42
```

![diagram](docs/pixel.png)
"""
SELFTEST_TARGET = "# Target\n\n## Second part\n\nText.\n"
SELFTEST_BROKEN = "# Broken\n\nSee [nowhere](missing.md) and [bad anchor](#nope).\n\n#### Skipped\n\n```\nno language\n```\n\n![](x.png)\n"
PIXEL_PNG = bytes.fromhex(
    "89504e470d0a1a0a0000000d4948445200000001000000010806000000"
    "1f15c4890000000d49444154789c6360f8cfc0f01f0005000201a5f5"
    "2ad00000000049454e44ae426082"
)


def png_size(path: Path) -> tuple[int, int]:
    head = path.read_bytes()[16:24]
    return int.from_bytes(head[:4], "big"), int.from_bytes(head[4:], "big")


def selftest() -> int:
    failures = []
    with tempfile.TemporaryDirectory(dir="/srv/lanes/tools") as tmp:
        root = Path(tmp)
        (root / "docs").mkdir()
        (root / "README.md").write_text(SELFTEST_MD)
        (root / "docs" / "target.md").write_text(SELFTEST_TARGET)
        (root / "docs" / "pixel.png").write_bytes(PIXEL_PNG)
        (root / "broken.md").write_text(SELFTEST_BROKEN)
        manifest = render(root / "README.md", root, root / "out", "light", None)
        page = (root / "out" / "page.html").read_text()
        expect = {
            "table": "<markdown-accessiblity-table><table" in page,
            "details": "<details>" in page and "<summary>Full trace</summary>" in page,
            "highlighted code": '<span class="pl-k">def</span>' in page,
            "relative link resolved": (root / "docs" / "target.md").as_uri() + "#second-part" in page,
            "heading anchor": 'id="the-table"' in page,
        }
        failures += [name for name, ok in expect.items() if not ok]
        widths = {"desktop": DESKTOP, "phone": PHONE}
        for shot in manifest["shots"]:
            w, h = png_size(root / "out" / shot["file"])
            if w != widths[shot["file"].split("-")[0]] or h < 200:
                failures.append(f"{shot['file']} is {w}x{h}")
        if len(manifest["shots"]) != 5:
            failures.append(f"expected 5 screenshots, got {len(manifest['shots'])}")
        closed, opened = (png_size(root / "out" / n)[1] for n in ("desktop-light.png", "desktop-light-details-open.png"))
        if opened <= closed:
            failures.append(f"opening <details> did not grow the page ({closed} -> {opened})")
        if check(root / "README.md", root, None):
            failures.append("clean sample produced findings")
        found = {f.message.split(":")[0].split(" (")[0] for f in check(root / "broken.md", root, None)}
        for want in ("broken relative link", "missing anchor #nope in this file", "heading skips a level",
                     "code block has no language", "image has no alt text"):
            if want not in found:
                failures.append(f"check missed: {want} (got {sorted(found)})")
    for f in failures:
        print(f"SELFTEST FAIL {f}")
    print("SELFTEST PASS" if not failures else f"SELFTEST FAILED ({len(failures)})")
    return 1 if failures else 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Render Markdown like GitHub, take screenshots, or check it.")
    ap.add_argument("file", nargs="?", type=Path)
    ap.add_argument("--repo-root", type=Path, help="repository root for relative links (default: git top level, else the file's directory)")
    ap.add_argument("--out", type=Path, help="output directory (default: ./render-<name>)")
    ap.add_argument("--check", action="store_true", help="report link, anchor, alt-text, table, heading and code-block problems; exit 1 on errors")
    ap.add_argument("--repo-url", help="GitHub URL of this repository, to check absolute links into its default branch (default: from git remote)")
    ap.add_argument("--tiles", choices=["light", "all", "none"], default="light", help="tiled screenshots for pages taller than %d px" % SHOT_CAP)
    ap.add_argument("--layout", choices=["readme", "blob"], help="content width of the repository front page (838 px) or a file page (861 px)")
    ap.add_argument("--selftest", action="store_true")
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    if not args.file:
        ap.error("FILE is required")
    path = args.file.resolve()
    repo_root = (args.repo_root or default_repo_root(path)).resolve()
    if args.check:
        findings = check(path, repo_root, args.repo_url or default_repo_url(repo_root))
        rel = path.relative_to(repo_root) if path.is_relative_to(repo_root) else path
        for f in findings:
            print(f"{f.level} {rel}:{f.line}: {f.message}")
        errors = sum(f.level == "ERROR" for f in findings)
        print(f"{errors} errors, {len(findings) - errors} warnings", file=sys.stderr)
        return 1 if errors else 0
    out = (args.out or Path.cwd() / f"render-{path.stem}").resolve()
    manifest = render(path, repo_root, out, args.tiles, args.layout)
    for shot in manifest["shots"]:
        note = f", truncated at {SHOT_CAP}px, {len(shot['tiles'])} tiles" if shot["truncated"] else ""
        print(f"{out / shot['file']}  (page {shot['page_height']}px{note})")
    print(f"{out / 'page.html'}  ({manifest['seconds']['total']}s)")
    if manifest["slow_images"]:
        print("note: some images were still loading after 15 s", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
