"""Markdown -> Matrix HTML for the status room.

Uses markdown-it-py (CommonMark plus tables and strikethrough, single newlines kept as line breaks) when it is
installed; render() returns None otherwise and the caller falls back to its simple renderer. Plain text runs go
through the caller's linkify(), so repo#N, URLs, room aliases and user IDs become direct links everywhere except
inside code and inside links. Raw HTML is not allowed, except fold lines of their own:
`<details>`, `<summary>Title</summary>` and `</details>`, each with a blank line before and after.
"""
import html
import re

try:
    from markdown_it import MarkdownIt
except ImportError:  # fresh workstation without markdown-it-py
    MarkdownIt = None

_FOLD = [
    (re.compile(r'<p>&lt;details&gt;</p>'), '<details>'),
    (re.compile(r'<p>&lt;summary&gt;(.*?)&lt;/summary&gt;</p>', re.S), r'<summary>\1</summary>'),
    (re.compile(r'<p>&lt;/details&gt;</p>'), '</details>'),
]


def _text_rule(self, tokens, idx, options, env):
    depth = 0
    for t in tokens[:idx]:
        if t.type == 'link_open':
            depth += 1
        elif t.type == 'link_close':
            depth -= 1
    content = tokens[idx].content
    return html.escape(content) if depth > 0 else env['linkify'](content)


def render(text, linkify):
    if MarkdownIt is None:
        return None
    md = MarkdownIt('commonmark', {'breaks': True, 'html': False}).enable(['table', 'strikethrough'])
    md.add_render_rule('text', _text_rule)
    out = md.render(text, {'linkify': linkify})
    for rx, rep in _FOLD:
        out = rx.sub(rep, out)
    return out.strip()
