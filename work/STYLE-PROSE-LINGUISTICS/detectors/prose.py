"""Reduce GitHub markdown, commit messages or reStructuredText to plain prose.

`clean()` drops what a reader does not read as prose (code, folds, quotes,
tables, logs, headings, trailer lines) and replaces inline code, URLs and
issue references with the placeholder words CODE, LINK and REF so the
parser still sees a noun phrase. Every character of the result keeps the
index of the original character it came from, so a detector span on the
prose maps back onto the text the writer typed.
"""

import re
from dataclasses import dataclass, field

PLACEHOLDERS = frozenset({"CODE", "LINK", "REF"})


@dataclass
class Prose:
    text: str
    offsets: list
    flags: dict = field(default_factory=dict)
    list_item_starts: list = field(default_factory=list)

    def orig_span(self, start, end):
        if start >= end or not self.offsets:
            return (0, 0)
        return (self.offsets[start], self.offsets[end - 1] + 1)


class _Buf:
    __slots__ = ("chars", "offs")

    def __init__(self, chars="", offs=None):
        self.chars = chars
        self.offs = list(offs) if offs is not None else []

    @classmethod
    def from_slice(cls, text, start, end):
        return cls(text[start:end], range(start, end))

    def sub(self, rx, repl):
        out_c, out_o, pos = [], [], 0
        for m in rx.finditer(self.chars):
            out_c.append(self.chars[pos:m.start()])
            out_o.extend(self.offs[pos:m.start()])
            new = repl(m)
            if isinstance(new, tuple):
                kept_start, kept_end = new
                out_c.append(self.chars[kept_start:kept_end])
                out_o.extend(self.offs[kept_start:kept_end])
            elif new:
                out_c.append(new)
                anchor = self.offs[m.start()] if m.start() < len(self.offs) else (self.offs[-1] if self.offs else 0)
                out_o.extend([anchor] * len(new))
            pos = m.end()
        out_c.append(self.chars[pos:])
        out_o.extend(self.offs[pos:])
        return _Buf("".join(out_c), out_o)


def _group(name):
    return lambda m: (m.start(name), m.end(name))


def _const(word):
    return lambda m: word


_DELETE = _const("")

_HTML_COMMENT_RX = re.compile(r"<!--.*?(?:-->|\Z)", re.S)
_DETAILS_TAG_RX = re.compile(r"<(/?)details\b[^>]*>", re.I)
_FENCE_RX = re.compile(r"^[ \t]{0,3}(`{3,}|~{3,})")

_QUOTE_RX = re.compile(r"^\s*>")
_WROTE_RX = re.compile(r"^\s*On .{3,120} wrote:\s*$")
_TABLE_RX = re.compile(r"^\s*\|")
_TABLE_SEP_RX = re.compile(r"^\s*:?-{3,}:?\s*(\|\s*:?-{3,}:?\s*)+\|?\s*$")
_ATX_RX = re.compile(r"^\s{0,3}#{1,6}(\s|$)")
_SETEXT_RX = re.compile(r"^\s{0,3}(=+|-+)\s*$")
_HRULE_RX = re.compile(r"^\s{0,3}([-*_])(\s*\1){2,}\s*$")
_REF_TOKEN = r"(?:(?:https?://\S+)|(?:[\w.-]+/[\w.-]+)?#\d+|GH-\d+|\b[0-9a-f]{7,40}\b|REF|LINK)"
_TRAILER_RX = re.compile(
    r"^\s*[-*]?\s*(?:fix(?:es|ed)?|close[sd]?|resolve[sd]?|related(?:\s+to)?|relates\s+to|refs?|see(?:\s+also)?|requires|"
    r"depends\s+on|follow-?up\s+(?:to|of|for)|part\s+of|replaces|supersedes|reverts?|backport\s+of|cherry[- ]picked\s+from(?:\s+commit)?|"
    r"upstream|for|ref\.?)\b[:\s]*" + r"(?:" + _REF_TOKEN + r"[\s,.;]*(?:and\s+|&\s+)?)+$",
    re.I,
)
_BARE_REF_LINE_RX = re.compile(r"^\s*[-*]?\s*(?:" + _REF_TOKEN + r"[\s,.;]*)+$", re.I)
_TAG_TRAILER_RX = re.compile(
    r"^\s*(?:signed-off-by|co-authored-by|reviewed-by|acked-by|tested-by|reported-by|suggested-by|cc|change-id|link|"
    r"fixes|closes|requires|depends-on|backport|bug|resolves|helped-by|assisted-by|generated-by)\s*:\s*\S.*$",
    re.I,
)
_CHERRY_RX = re.compile(r"^\s*\(cherry[- ]picked from commit [0-9a-f]+\)\s*$", re.I)
_DISCLOSURE_RX = re.compile(r"^\s*[_*]*\s*written with ai assistance\.?\s*[_*]*\s*$", re.I)
_BOTLINE_RX = re.compile(r"^\s*[-*]?\s*qubesos-bot:", re.I)
_HOWTO_RX = re.compile(r"^\s*\[how to file a helpful issue\]", re.I)
_IMAGE_LINE_RX = re.compile(r"^\s*(?:!\[[^\]]*\]\([^)]*\)|<img\b[^>]*>|<p\b[^>]*>|</p>|<br\s*/?>)\s*$", re.I)
_INDENT_RX = re.compile(r"^( {4,}|\t)")
_LIST_RX = re.compile(r"^(?P<ind>\s*)(?P<mark>[-*+]|\d{1,3}[.)])\s+(?:\[[ xX]\]\s+)?")
_BOLD_LABEL_RX = re.compile(r"^\s*[-*+]\s+\*\*[^*\n]{1,60}?:?\*\*\s*:?")
_LOG_RX = re.compile(
    r"(\b\d{1,2}:\d{2}:\d{2}\b|^\s*Traceback \(most recent|^\s*File \".*\", line \d+|^\s*\$\s|^\s*\[[\w.-]+@[\w.-]+|"
    r"^\s*[\w.-]+@[\w.-]+[:~]|^\s*(?:sudo|qvm-[\w-]+|dnf|apt(?:-get)?|git|cd|ls|cat|echo|make|python3?|systemctl|journalctl)\s+\S+\s*$)"
)
_PROSE_WORD_RX = re.compile(r"^[(\"'“‘]*(?:[A-Za-z][A-Za-z'’-]*|CODE|LINK|REF|\d+(?:\.\d+)?%?)[)\"'”’.,;:!?]*$")

_IMAGE_RX = re.compile(r"!\[[^\]]*\]\([^)]*\)")
_LINK_RX = re.compile(r"\[(?P<t>[^\]\n]+)\]\((?:[^()\s]|\([^()\s]*\))+(?:\s+\"[^\"]*\")?\)")
_REFLINK_RX = re.compile(r"\[(?P<t>[^\]\n]+)\]\[[^\]\n]*\]")
_AUTOLINK_RX = re.compile(r"<https?://[^>\s]+>")
_INLINE_CODE_RX = re.compile(r"(`+)(?!`)(.+?)(?<!`)\1(?!`)")
_URL_RX = re.compile(r"\b(?:https?://|www\.)[^\s<>()\[\]]*[^\s<>()\[\].,;:!?'\"]")
_REPO_REF_RX = re.compile(r"\b[\w.-]+/[\w.-]+#\d+\b")
_HASH_REF_RX = re.compile(r"(?<![\w&/])#\d+\b|\bGH-\d+\b")
_SHA_RX = re.compile(r"\b(?=[0-9a-f]*\d)(?=[0-9a-f]*[a-f])[0-9a-f]{7,40}\b")
_PATH_RX = re.compile(r"(?<![\w/])(?:~|\.{1,2})?/(?:[\w.+@-]+/)*[\w.+@-]+/?|\b[\w.-]+(?:/[\w.+@-]+){2,}")
_HTML_TAG_RX = re.compile(r"</?[a-zA-Z][\w-]*(?:\s[^<>]*)?/?>")
_ENTITY_MAP = {"&amp;": "&", "&lt;": "<", "&gt;": ">", "&nbsp;": " ", "&quot;": '"', "&#39;": "'"}
_ENTITY_RX = re.compile("|".join(map(re.escape, _ENTITY_MAP)))
_STRONG_RX = re.compile(r"(\*\*|__)(?=\S)(?P<t>.+?)(?<=\S)\1")
_EM_STAR_RX = re.compile(r"(?<![\w*])\*(?=[^\s*])(?P<t>[^*\n]+?)(?<=[^\s*])\*(?![\w*])")
_EM_UNDER_RX = re.compile(r"(?<![\w_])_(?=[^\s_])(?P<t>[^_\n]+?)(?<=[^\s_])_(?![\w_])")
_STRIKE_RX = re.compile(r"~~(?P<t>.+?)~~|(?<!\S)~(?=[^\s~])[^~\n]+?(?<=[^\s~])~(?!\S)")
_EMOJI_RX = re.compile("[\U0001F000-\U0001FAFF\u2600-\u27BF\u2B00-\u2BFF\uFE0F]")
_SPACES_RX = re.compile(r"[ \t\u00a0]{2,}|\t")


def _mask_regions(text):
    mask = bytearray(len(text))

    def fill(a, b):
        mask[a:b] = b"\x01" * (b - a)

    for m in _HTML_COMMENT_RX.finditer(text):
        fill(m.start(), m.end())
    depth, start = 0, 0
    for m in _DETAILS_TAG_RX.finditer(text):
        if mask[m.start()]:
            continue
        if m.group(1) == "":
            if depth == 0:
                start = m.start()
            depth += 1
        elif depth > 0:
            depth -= 1
            if depth == 0:
                fill(start, m.end())
    if depth > 0:
        fill(start, len(text))
    pos, fence = 0, None
    for line in text.splitlines(keepends=True):
        end = pos + len(line)
        m = _FENCE_RX.match(line)
        if fence is None:
            if m and not mask[pos]:
                fence = (m.group(1)[0], len(m.group(1)), pos)
        elif m and m.group(1)[0] == fence[0] and len(m.group(1)) >= fence[1] and line.strip() == m.group(1):
            fill(fence[2], end)
            fence = None
        pos = end
    if fence is not None:
        fill(fence[2], len(text))
    return mask


def _is_prose_line(s):
    if _LOG_RX.search(s):
        return False
    toks = s.split()
    if not toks:
        return False
    words = sum(1 for t in toks if _PROSE_WORD_RX.match(t))
    if len(toks) <= 2:
        return words == len(toks) and not re.search(r"[=/\\{}<>|$]", s)
    return words / len(toks) >= 0.6


def _inline(buf, flags):
    buf = buf.sub(_IMAGE_RX, _DELETE)
    buf = buf.sub(_AUTOLINK_RX, _const("LINK"))
    buf = buf.sub(_LINK_RX, _group("t"))
    buf = buf.sub(_REFLINK_RX, _group("t"))
    n_code = len(_INLINE_CODE_RX.findall(buf.chars))
    flags["inline_code"] = flags.get("inline_code", 0) + n_code
    buf = buf.sub(_INLINE_CODE_RX, _const("CODE"))
    buf = buf.sub(_URL_RX, _const("LINK"))
    buf = buf.sub(_REPO_REF_RX, _const("REF"))
    buf = buf.sub(_HASH_REF_RX, _const("REF"))
    buf = buf.sub(_SHA_RX, _const("REF"))
    buf = buf.sub(_PATH_RX, _const("CODE"))
    buf = buf.sub(_HTML_TAG_RX, _DELETE)
    buf = buf.sub(_ENTITY_RX, lambda m: _ENTITY_MAP[m.group(0)])
    buf = buf.sub(_STRONG_RX, _group("t"))
    buf = buf.sub(_EM_STAR_RX, _group("t"))
    buf = buf.sub(_EM_UNDER_RX, _group("t"))
    buf = buf.sub(_STRIKE_RX, _DELETE)
    n_emoji = len(_EMOJI_RX.findall(buf.chars))
    if n_emoji:
        flags["emoji"] = flags.get("emoji", 0) + n_emoji
        buf = buf.sub(_EMOJI_RX, _DELETE)
    buf = buf.sub(_SPACES_RX, _const(" "))
    return buf


def _classify_line(s, prev_kind, flags):
    if not s.strip():
        return "blank"
    if _QUOTE_RX.match(s):
        flags["quote_lines"] = flags.get("quote_lines", 0) + 1
        return "drop"
    if _WROTE_RX.match(s):
        return "drop"
    if _TABLE_RX.match(s) or _TABLE_SEP_RX.match(s):
        flags["table_lines"] = flags.get("table_lines", 0) + 1
        return "drop"
    if _HRULE_RX.match(s):
        return "drop"
    if _ATX_RX.match(s):
        flags["headings"] = flags.get("headings", 0) + 1
        return "drop"
    if _DISCLOSURE_RX.match(s):
        flags["disclosure"] = 1
        return "drop"
    if _CHERRY_RX.match(s) or _TAG_TRAILER_RX.match(s) or _TRAILER_RX.match(s) or _BARE_REF_LINE_RX.match(s):
        flags["trailer_lines"] = flags.get("trailer_lines", 0) + 1
        return "drop"
    if _BOTLINE_RX.match(s) or _HOWTO_RX.match(s) or _IMAGE_LINE_RX.match(s):
        return "drop"
    if _LIST_RX.match(s):
        flags["list_items"] = flags.get("list_items", 0) + 1
        if _BOLD_LABEL_RX.match(s):
            flags["bold_label_items"] = flags.get("bold_label_items", 0) + 1
        return "item"
    if _INDENT_RX.match(s):
        if prev_kind in ("item", "cont") and len(s) - len(s.lstrip()) <= 8 and _is_prose_line(s):
            return "cont"
        flags["code_lines"] = flags.get("code_lines", 0) + 1
        return "drop"
    if not _is_prose_line(_INLINE_CODE_RX.sub("CODE", _URL_RX.sub("LINK", s))):
        flags["log_lines"] = flags.get("log_lines", 0) + 1
        return "drop"
    return "cont" if prev_kind in ("item", "cont", "text") else "text"


def clean(text, kind="markdown"):
    """Return the prose of `text` as a `Prose` object.

    kind is "markdown" (GitHub bodies and comments), "commit" (commit
    messages: same rules, hard-wrapped lines joined) or "rst" (qubes-doc).
    """
    if kind == "rst":
        return clean_rst(text)
    text = text or ""
    flags = {}
    mask = _mask_regions(text)
    flags["details"] = len(re.findall(r"<details\b", text, re.I))
    flags["code_blocks"] = sum(1 for line in text.splitlines() if _FENCE_RX.match(line)) // 2

    lines = []
    pos = 0
    for raw in text.splitlines(keepends=True):
        start, end = pos, pos + len(raw)
        pos = end
        stripped_end = end
        while stripped_end > start and text[stripped_end - 1] in "\r\n":
            stripped_end -= 1
        visible = [i for i in range(start, stripped_end) if not mask[i]]
        if not visible:
            lines.append(None)
            continue
        if len(visible) == stripped_end - start:
            lines.append(_Buf.from_slice(text, start, stripped_end))
        else:
            lines.append(_Buf("".join(text[i] for i in visible), visible))

    setext_heading = set()
    for i in range(len(lines) - 1):
        a, b = lines[i], lines[i + 1]
        if a is not None and b is not None and a.chars.strip() and _SETEXT_RX.match(b.chars) and not _LIST_RX.match(a.chars):
            if re.match(r"^\s{0,3}=+\s*$", b.chars) or len(b.chars.strip()) >= 3:
                setext_heading.add(i)
                setext_heading.add(i + 1)

    paragraphs = []
    current = None
    prev_kind = "blank"
    item_para_idx = set()
    for i, buf in enumerate(lines):
        if buf is None:
            kind = "blank"
        elif i in setext_heading:
            flags["headings"] = flags.get("headings", 0) + (1 if i + 1 in setext_heading else 0)
            kind = "drop"
        else:
            kind = _classify_line(buf.chars, prev_kind, flags)
        if kind in ("blank", "drop"):
            if current is not None:
                paragraphs.append(current)
                current = None
            prev_kind = "blank" if kind == "blank" else "drop"
            continue
        if kind == "item":
            m = _LIST_RX.match(buf.chars)
            buf = _Buf(buf.chars[m.end():], buf.offs[m.end():])
            if current is not None:
                paragraphs.append(current)
            current = []
            item_para_idx.add(len(paragraphs))
        elif kind == "text" or current is None:
            if current is not None:
                paragraphs.append(current)
            current = []
        buf = _inline(_Buf(buf.chars.strip(), buf.offs[len(buf.chars) - len(buf.chars.lstrip()):][: len(buf.chars.strip())]), flags)
        if buf.chars.strip():
            current.append(buf)
        prev_kind = kind
    if current is not None:
        paragraphs.append(current)

    out_c, out_o, item_starts = [], [], []
    para_count = 0
    for idx, para in enumerate(paragraphs):
        para = [b for b in para if b.chars.strip()]
        if not para:
            continue
        if out_c:
            out_c.append("\n\n")
            anchor = para[0].offs[0] if para[0].offs else (out_o[-1] if out_o else 0)
            out_o.extend([anchor, anchor])
        if idx in item_para_idx:
            item_starts.append(sum(len(c) for c in out_c))
        for j, b in enumerate(para):
            if j:
                out_c.append(" ")
                out_o.append(b.offs[0] if b.offs else out_o[-1])
            out_c.append(b.chars)
            out_o.extend(b.offs)
        para_count += 1
    flags["paragraphs"] = para_count
    prose = "".join(out_c)
    return Prose(prose, out_o, flags, item_starts)


_RST_HEADING_UNDERLINE_RX = re.compile(r"^([=\-~^\"'`#*+<>:._])\1{2,}\s*$")
_RST_DIRECTIVE_RX = re.compile(r"^(\s*)\.\.\s+([\w:-]+)::(.*)$")
_RST_COMMENT_RX = re.compile(r"^(\s*)\.\.(\s|$)")
_RST_KEEP_DIRECTIVES = {"note", "warning", "tip", "important", "caution", "attention", "hint", "danger", "error", "admonition", "seealso"}
_RST_ROLE_RX = re.compile(r":[\w:-]+:`(?P<t>[^`<]*?)\s*(?:<[^`>]*>)?`")
_RST_ROLE_BARE_RX = re.compile(r":[\w:-]+:`(?P<t>[^`]*)`")
_RST_LINK_RX = re.compile(r"`(?P<t>[^`<]+?)\s*<[^`>]*>`__?")
_RST_LITERAL_RX = re.compile(r"``[^`]+``")
_RST_SIMPLE_REF_RX = re.compile(r"`(?P<t>[^`]+)`_{1,2}")
_RST_INTERP_RX = re.compile(r"`(?P<t>[^`]+)`")
_RST_SUBST_RX = re.compile(r"\|[\w -]+\|_?")
_RST_FOOT_RX = re.compile(r"\[(?:#[\w-]*|\*|\d+)\]_")
_RST_FIELD_RX = re.compile(r"^\s*:[\w -]+:(\s|$)")
_RST_GRID_RX = re.compile(r"^\s*[+|]")
_RST_SIMPLE_TABLE_RX = re.compile(r"^\s*=+(\s+=+)+\s*$")


def clean_rst(text):
    text = text or ""
    flags = {}
    raw_lines = text.splitlines(keepends=True)
    starts = []
    pos = 0
    for line in raw_lines:
        starts.append(pos)
        pos += len(line)
    n = len(raw_lines)
    drop = [False] * n
    i = 0
    while i < n:
        line = raw_lines[i].rstrip("\r\n")
        nxt = raw_lines[i + 1].rstrip("\r\n") if i + 1 < n else ""
        if line.strip() and _RST_HEADING_UNDERLINE_RX.match(nxt) and len(nxt.strip()) >= len(line.strip()) - 2:
            drop[i] = drop[i + 1] = True
            if i > 0 and _RST_HEADING_UNDERLINE_RX.match(raw_lines[i - 1].rstrip("\r\n")):
                drop[i - 1] = True
            flags["headings"] = flags.get("headings", 0) + 1
            i += 2
            continue
        m = _RST_DIRECTIVE_RX.match(line)
        literal = line.rstrip().endswith("::") and not m
        if m or literal or (_RST_COMMENT_RX.match(line) and not m):
            base = len(line) - len(line.lstrip())
            keep_body = bool(m) and m.group(2).lower() in _RST_KEEP_DIRECTIVES
            if literal:
                raw_lines[i] = raw_lines[i].replace("::", ":", 1) if not line.strip() == "::" else "\n"
            else:
                drop[i] = True
            j = i + 1
            while j < n:
                body = raw_lines[j].rstrip("\r\n")
                if body.strip() and (len(body) - len(body.lstrip())) <= base:
                    break
                if not keep_body:
                    drop[j] = True
                elif _RST_FIELD_RX.match(body):
                    drop[j] = True
                j += 1
            if not keep_body:
                flags["code_lines"] = flags.get("code_lines", 0) + (j - i - 1)
            i = j if not keep_body else i + 1
            continue
        if _RST_GRID_RX.match(line) or _RST_SIMPLE_TABLE_RX.match(line) or _RST_FIELD_RX.match(line):
            drop[i] = True
        i += 1

    pieces = []
    for k, line in enumerate(raw_lines):
        content = line.rstrip("\r\n")
        if drop[k]:
            pieces.append(("", starts[k]))
            continue
        if content.startswith((" ", "\t")):
            content_stripped = content.lstrip()
            lead = len(content) - len(content_stripped)
            pieces.append((content_stripped, starts[k] + lead))
        else:
            pieces.append((content, starts[k]))

    md_lines = []
    md_offs = []
    for content, off in pieces:
        c = _RST_LITERAL_RX.sub(lambda m: "`" + "x" * max(1, len(m.group(0)) - 2) + "`", content)
        md_lines.append(c)
        md_offs.append(off)

    joined_chars = []
    joined_offs = []
    for c, off in zip(md_lines, md_offs):
        buf = _Buf(c, range(off, off + len(c)))
        buf = buf.sub(_RST_LINK_RX, _group("t"))
        buf = buf.sub(_RST_ROLE_RX, _group("t"))
        buf = buf.sub(_RST_ROLE_BARE_RX, _group("t"))
        buf = buf.sub(_RST_SUBST_RX, _DELETE)
        buf = buf.sub(_RST_FOOT_RX, _DELETE)
        buf = buf.sub(_RST_SIMPLE_REF_RX, _group("t"))
        joined_chars.append(buf.chars + "\n")
        joined_offs.extend(buf.offs)
        joined_offs.append(buf.offs[-1] if buf.offs else off)
    md = "".join(joined_chars)
    inner = clean(md, kind="markdown")
    offsets = [joined_offs[o] if o < len(joined_offs) else (joined_offs[-1] if joined_offs else 0) for o in inner.offsets]
    for k, v in flags.items():
        inner.flags[k] = inner.flags.get(k, 0) + v
    return Prose(inner.text, offsets, inner.flags, inner.list_item_starts)
