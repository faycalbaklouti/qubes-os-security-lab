"""Style warnings for Qubes prose, in the terms of qubes-description-quality D0.

Every detector takes the text as typed (`kind` is "markdown" for GitHub
bodies and comments, "commit" for commit messages, "rst" for qubes-doc) and
returns StyleWarning objects whose `start`/`end` index that original text.
Detectors only warn; a text never passes or fails on their output alone.
"""

import functools
import os
from dataclasses import dataclass

from . import checks
from . import lexicon as lx
from .nlp import load
from .prose import clean

__all__ = [
    "StyleWarning", "nominalization_density", "light_verbs", "hedges", "intensifiers", "discourse_markers",
    "unclear_anaphora", "vague_quantifiers", "agentless_passive", "clefts_existentials", "noun_stacks",
    "long_sentences", "dash_semicolon_chains", "phatic_formulas", "commit_subject", "identifier_density",
    "heavy_subjects", "stacked_parentheticals", "self_reference", "framing_opener", "possessive_chains",
    "detect_all",
]


@dataclass(frozen=True)
class StyleWarning:
    code: str
    check: str
    sub: str
    start: int
    end: int
    quote: str
    note: str
    rewrite: str
    level: str = "low"


CHECK_LEVEL = {
    "identifier_density": "high", "dash_semicolon": "high", "parenthetical": "high", "long_sentence": "high",
    "possessive": "high", "self_reference": "high", "framing_opener": "high", "phatic": "high",
    "discourse_marker": "high", "intensifier": "high", "commit_subject": "high", "cleft_existential": "low",
    "heavy_subject": "low", "noun_stack": "low", "light_verb": "low", "nominalization": "low", "hedge": "low",
    "vague_quantifier": "low", "agentless_passive": "low", "unclear_anaphora": "low",
}


@functools.lru_cache(maxsize=32)
def _parsed(text, kind):
    prose = clean(text, kind=kind)
    return prose, load()(prose.text)


def _emit(text, kind, finder, check, keep=lambda f: True, **kw):
    prose, doc = _parsed(text, kind)
    out = []
    for f in finder(doc, **kw):
        if not keep(f):
            continue
        a, b = prose.orig_span(f.start, f.end)
        out.append(StyleWarning(f.code, check, f.sub, a, b, text[a:b], f.note, f.rewrite, CHECK_LEVEL[check]))
    return out


NOMINAL_WARN = frozenset({"subject_of_light_predicate", "dense"})
PUFFERY_WARN = lx.EVALUATIVE_PUFFERY - {"minimal", "deterministic", "real-world", "key", "significant", "substantial",
                                        "critical", "legitimate"}
HEDGE_WARN = frozenset({"stack", "adv:potentially", "impersonal:it seems that", "impersonal:it appears that",
                        "impersonal:it is possible that"})
AMPLIFIERS_WARN = frozenset({
    "seamlessly", "fundamentally", "inherently", "crucially", "critically", "deterministically", "truly", "deeply",
    "incredibly", "significantly", "substantially", "vastly", "massively", "hugely",
})
AI_VOCAB_WARN = frozenset(lx.AI_VOCABULARY - {"ensure", "harness", "align", "landscape"})
EXTRAPOSITION_WARN = frozenset({"worth", "important", "notable", "noteworthy", "crucial", "essential", "critical"})
DASH_WARN = frozenset({"em_dash", "en_dash", "double_hyphen", "dash_pair"})
VERBS_FILE = os.path.join(os.path.dirname(__file__), "data", "verbs.txt")


def nominalization_density(text, kind="markdown"):
    return _emit(text, kind, checks.nominalizations, "nominalization", lambda f: f.sub in NOMINAL_WARN)


def light_verbs(text, kind="markdown"):
    return _emit(text, kind, checks.light_verbs, "light_verb", lambda f: f.sub != "periphrasis:a number of")


def hedges(text, kind="markdown"):
    return _emit(text, kind, checks.hedges, "hedge", lambda f: f.sub in HEDGE_WARN, stack_window=3)


def intensifiers(text, kind="markdown"):
    def keep(f):
        kind_, _, lem = f.sub.partition(":")
        return ((kind_ == "puffery" and lem in PUFFERY_WARN) or (kind_ == "formal" and lem in AMPLIFIERS_WARN)
                or (kind_ == "ai_vocab" and lem in AI_VOCAB_WARN))
    seen = set()
    out = []
    for w in _emit(text, kind, checks.intensifiers, "intensifier", keep):
        if (w.start, w.end) not in seen:
            seen.add((w.start, w.end))
            out.append(w)
    return out


def discourse_markers(text, kind="markdown"):
    return _emit(text, kind, checks.discourse_markers, "discourse_marker",
                 lambda f: f.sub.split(":", 1)[1] in lx.DISCOURSE_TO_FLAG)


def unclear_anaphora(text, kind="markdown"):
    return _emit(text, kind, checks.initial_anaphora, "unclear_anaphora", lambda f: f.sub.endswith(":unclear"))


def vague_quantifiers(text, kind="markdown"):
    return _emit(text, kind, checks.vague_quantifiers, "vague_quantifier",
                 lambda f: f.sub[2:] in lx.VAGUE_QUANTIFIERS_TO_FLAG)


def agentless_passive(text, kind="markdown"):
    return _emit(text, kind, checks.passives, "agentless_passive", lambda f: f.sub == "agentless")


def clefts_existentials(text, kind="markdown"):
    def keep(f):
        if f.sub in ("it_cleft", "wh_cleft", "existential_rel"):
            return True
        return f.sub.startswith("extraposition:") and f.sub.split(":", 1)[1] in EXTRAPOSITION_WARN
    return _emit(text, kind, checks.clefts_existentials, "cleft_existential", keep)


def noun_stacks(text, kind="markdown"):
    return _emit(text, kind, checks.noun_stacks, "noun_stack", lambda f: f.sub == "common4+", verbs=_verbs())


def long_sentences(text, kind="markdown"):
    return _emit(text, kind, checks.long_sentences, "long_sentence")


def dash_semicolon_chains(text, kind="markdown"):
    dashes = _emit(text, kind, checks.dashes_semicolons, "dash_semicolon",
                   lambda f: f.sub in DASH_WARN or f.sub == "semicolon")
    return dashes


def phatic_formulas(text, kind="markdown"):
    return _emit(text, kind, checks.phatic, "phatic")


@functools.lru_cache(maxsize=1)
def _verbs():
    with open(VERBS_FILE, encoding="utf-8") as f:
        return frozenset(line.strip() for line in f if line.strip())


def commit_subject(subject):
    out = []
    for f in checks.commit_subject(subject, _verbs()):
        out.append(StyleWarning(f.code, "commit_subject", f.sub, f.start, f.end, subject[f.start:f.end], f.note,
                                f.rewrite, CHECK_LEVEL["commit_subject"]))
    return out


def identifier_density(text, kind="markdown"):
    return _emit(text, kind, checks.code_density, "identifier_density", limit=3)


def heavy_subjects(text, kind="markdown"):
    return _emit(text, kind, checks.heavy_subjects, "heavy_subject", min_words=8)


def stacked_parentheticals(text, kind="markdown"):
    return _emit(text, kind, checks.parentheses, "parenthetical",
                 lambda f: f.sub in ("two_parentheticals", "nested_parenthesis"))


def self_reference(text, kind="markdown"):
    return _emit(text, kind, checks.self_reference, "self_reference")


def framing_opener(text, kind="markdown"):
    return _emit(text, kind, checks.framing_opener, "framing_opener")


def possessive_chains(text, kind="markdown"):
    return _emit(text, kind, checks.possessives, "possessive", lambda f: f.sub in ("chain", "identifier"))


PROSE_DETECTORS = (
    nominalization_density, light_verbs, hedges, intensifiers, discourse_markers, unclear_anaphora,
    vague_quantifiers, agentless_passive, clefts_existentials, noun_stacks, long_sentences, dash_semicolon_chains,
    phatic_formulas, identifier_density, heavy_subjects, stacked_parentheticals, self_reference, framing_opener,
    possessive_chains,
)


def detect_all(text, kind="markdown", text_type=None):
    if text_type == "commit_subject":
        return commit_subject(text)
    out = []
    for det in PROSE_DETECTORS:
        if det in (framing_opener, self_reference) and text_type not in (None, "pr_description", "commit_body"):
            continue
        out.extend(det(text, kind))
    return sorted(out, key=lambda w: (w.start, w.code))
