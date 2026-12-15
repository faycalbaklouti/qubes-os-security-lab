import re
from dataclasses import dataclass

from . import lexicon as lx
from .prose import PLACEHOLDERS


@dataclass
class Finding:
    code: str
    sub: str
    start: int
    end: int
    note: str = ""
    rewrite: str = ""


_NOMINAL_RX = re.compile(lx.NOMINAL_SUFFIX_RX)
_FIRST_PERSON_RX = re.compile(lx.FIRST_PERSON_STANCE_RX, re.I)
_IMPERSONAL_RX = re.compile(lx.IMPERSONAL_STANCE_RX, re.I)
_SELF_REF_RX = re.compile(lx.SELF_REFERENCE_RX, re.I)
_OPENER_RX = re.compile(lx.PHATIC_OPENER_RX, re.I)
_CLOSER_RX = re.compile(lx.PHATIC_CLOSER_RX, re.I)
_FORMULAIC_RX = re.compile(lx.COMMIT_FORMULAIC_RX, re.I)
_PREFIX_RX = re.compile(lx.COMMIT_PREFIX_RX)
_PERIPHRASIS_RX = re.compile(
    r"\b(?:(?:is|are|was|were|be|being|been)\s+responsible\s+for|" + "|".join(
        re.escape(p) for p in sorted(lx.PERIPHRASES, key=len, reverse=True) if p != "responsible for") + r")\b",
    re.I,
)
_MULTI_QUANT = [q for q in lx.VAGUE_QUANTIFIERS if " " in q]
_MULTI_QUANT_RX = re.compile(r"\b(?:" + "|".join(re.escape(q) for q in sorted(_MULTI_QUANT, key=len, reverse=True)) + r")\b", re.I)
_SINGLE_QUANT = {q for q in lx.VAGUE_QUANTIFIERS if " " not in q}
_DISCOURSE = sorted(((m, "formal") for m in lx.DISCOURSE_FORMAL), key=lambda x: -len(x[0]))
_DISCOURSE += sorted(((m, "plain") for m in lx.DISCOURSE_PLAIN), key=lambda x: -len(x[0]))
_DASH_RX = re.compile(r"(?P<em>\u2014)|(?P<en>(?<=\s)\u2013(?=\s))|(?P<dbl>(?<=\w)\s?--\s?(?=\w))|(?P<sp>(?<=\w[\w.,)\"'])\s-\s(?=[\w(\"']))")
_SEMI_RX = re.compile(r";")
_MODAL_NORMAL = {"ca": "can", "wo": "will", "'ll": "will", "\u2019ll": "will", "'d": "would", "\u2019d": "would", "sha": "shall"}
SUB_DEPS = frozenset({"ccomp", "xcomp", "advcl", "relcl", "acl", "csubj", "csubjpass"})
CLAUSE_DEPS = SUB_DEPS | {"parataxis", "conj"}
SUBORDINATORS = frozenset({"if", "when", "because", "since", "while", "although", "though", "as", "once", "unless",
                           "after", "before", "whenever", "until", "whereas", "where"})
_EXPLETIVE_HEADS = frozenset({"be", "seem", "appear", "look", "turn", "happen", "make", "take", "matter", "help"})


def words(span):
    return [t for t in span if not t.is_punct and not t.is_space]


def bounds(sent):
    toks = [t for t in sent if not t.is_space]
    if not toks:
        return sent.start_char, sent.start_char
    return toks[0].idx, toks[-1].idx + len(toks[-1].text)


def _span(doc, i, j, code, sub, note="", rewrite=""):
    a, b = doc[i], doc[j - 1]
    return Finding(code, sub, a.idx, b.idx + len(b.text), note, rewrite)


def _is_nominal(tok):
    low = tok.lower_
    lem = tok.lemma_.lower()
    return (tok.pos_ == "NOUN" and len(low) >= 6 and bool(_NOMINAL_RX.search(low))
            and lem not in lx.NOMINAL_STOPLIST and low not in lx.NOMINAL_STOPLIST)


def nominalizations(doc):
    out = []
    for tok in doc:
        if not _is_nominal(tok):
            continue
        has_of = any(c.dep_ == "prep" and c.lower_ == "of" for c in tok.children)
        head = tok.head
        if tok.dep_ in ("dobj", "attr") and head.lemma_ in lx.LIGHT_VERBS | {"undergo", "require", "need"}:
            sub = "light_verb_object"
        elif tok.dep_ in ("nsubj", "nsubjpass") and (
                head.lemma_ in {"happen", "occur"}
                or (any(c.dep_ == "auxpass" for c in head.children) and head.lemma_ in {"perform", "do", "carry", "make", "conduct"})):
            sub = "subject_of_light_predicate"
        elif has_of:
            sub = "of_phrase"
        else:
            sub = "suffix"
        out.append(_span(doc, tok.i, tok.i + 1, "W2", sub,
                         "action hidden in a noun", "make the verb the predicate and its actor the subject"))
    for sent in doc.sents:
        n = sum(1 for t in sent if _is_nominal(t))
        if n >= 3:
            a, b = bounds(sent)
            out.append(Finding("W2", "dense", a, b, f"{n} nominalizations in one sentence",
                               "turn the main action back into a verb"))
    return out


def light_verbs(doc):
    out = []
    for tok in doc:
        if tok.lemma_ not in lx.LIGHT_VERBS or tok.pos_ not in ("VERB", "AUX"):
            continue
        if tok.lemma_ == "carry" and not any(c.dep_ == "prt" and c.lower_ == "out" for c in tok.children):
            continue
        for obj in tok.children:
            if obj.dep_ != "dobj" or obj.i < tok.i:
                continue
            lem = obj.lemma_.lower()
            if (tok.lemma_, lem) in lx.LIGHT_VERB_IDIOMS:
                continue
            if lem in lx.EVENT_NOUNS or _is_nominal(obj):
                out.append(_span(doc, tok.i, obj.i + 1, "W3", f"lvc:{tok.lemma_}+{lem}",
                                 "light verb plus event noun", f"use the verb the noun names ({lem})"))
    for sent in doc.sents:
        for m in _PERIPHRASIS_RX.finditer(sent.text):
            phrase = re.sub(r"\s+", " ", m.group(0).lower())
            key = "responsible for" if phrase.endswith("responsible for") else phrase
            out.append(Finding("W3", f"periphrasis:{key}", sent.start_char + m.start(), sent.start_char + m.end(),
                               "wordy periphrasis", lx.PERIPHRASES.get(key, "")))
    return out


def _modal_lemma(tok):
    return _MODAL_NORMAL.get(tok.lower_, tok.lemma_.lower())


def hedges(doc, stack_window=6):
    out = []
    for sent in doc.sents:
        items = []
        for tok in sent:
            low = tok.lower_
            if tok.tag_ == "MD":
                lem = _modal_lemma(tok)
                out.append(_span(doc, tok.i, tok.i + 1, "W4", f"modal:{lem}"))
                if lem in ("may", "might", "could"):
                    items.append(tok.i)
            elif low in lx.HEDGE_ADVERBS and tok.pos_ in ("ADV", "ADJ"):
                out.append(_span(doc, tok.i, tok.i + 1, "W4", f"adv:{low}"))
                items.append(tok.i)
            elif low in lx.APPROXIMATORS and tok.pos_ == "ADV":
                out.append(_span(doc, tok.i, tok.i + 1, "W4", f"approx:{low}"))
            elif low in lx.HEDGE_ADJECTIVES and tok.pos_ == "ADJ":
                out.append(_span(doc, tok.i, tok.i + 1, "W4", f"adj:{low}"))
                items.append(tok.i)
            elif tok.lemma_ in lx.HEDGE_VERBS and tok.pos_ == "VERB":
                subj = [c for c in tok.children if c.dep_ in ("nsubj", "nsubjpass")]
                first = bool(subj) and subj[0].lower_ in ("i", "we")
                comps = {c.dep_ for c in tok.children}
                if tok.lemma_ in ("seem", "appear", "tend") and comps & {"xcomp", "ccomp", "acomp", "oprd"}:
                    out.append(_span(doc, tok.i, tok.i + 1, "W4", f"verb:{tok.lemma_}"))
                    items.append(tok.i)
                elif tok.lemma_ in ("suggest", "indicate") and "ccomp" in comps and not first:
                    out.append(_span(doc, tok.i, tok.i + 1, "W4", f"verb:{tok.lemma_}"))
                    items.append(tok.i)
                elif first and tok.lemma_ not in ("seem", "appear", "tend", "suggest", "indicate"):
                    out.append(_span(doc, subj[0].i, tok.i + 1, "W4", f"first:{subj[0].lower_} {tok.lemma_}"))
        text = sent.text
        for m in _FIRST_PERSON_RX.finditer(text):
            phrase = m.group(0).lower()
            if re.match(r"(?:i|we) (?:think|believe|guess|suspect|suppose|assume|feel|wonder)$", phrase):
                continue
            out.append(Finding("W4", f"first:{phrase}", sent.start_char + m.start(), sent.start_char + m.end()))
        for m in _IMPERSONAL_RX.finditer(text):
            out.append(Finding("W4", f"impersonal:{m.group(0).lower()}", sent.start_char + m.start(),
                               sent.start_char + m.end()))
            span = doc.char_span(sent.start_char + m.start(), sent.start_char + m.end(), alignment_mode="expand")
            if not any(span.start <= i < span.end for i in items):
                items.append(span.start)
        items.sort()
        for a, b in zip(items, items[1:]):
            if 0 < b - a <= stack_window:
                out.append(_span(doc, a, b + 1, "W4", "stack", "two hedges on one claim",
                                 "keep one hedge and give its reason, or state the claim plainly"))
    return out


def intensifiers(doc):
    out = []
    for tok in doc:
        low, lem = tok.lower_, tok.lemma_.lower()
        if low in lx.INTENSIFIERS_PLAIN and tok.pos_ == "ADV" and tok.dep_ == "advmod":
            if low in ("so", "too") and tok.head.pos_ not in ("ADJ", "ADV"):
                continue
            if low == "pretty" and tok.head.pos_ not in ("ADJ", "ADV"):
                continue
            out.append(_span(doc, tok.i, tok.i + 1, "W5", f"plain:{low}"))
        elif low in lx.INTENSIFIERS_FORMAL and tok.pos_ == "ADV":
            out.append(_span(doc, tok.i, tok.i + 1, "W5", f"formal:{low}",
                             "amplifier", "delete it, or give the measurement that justifies it"))
        elif lem in lx.EVALUATIVE_PUFFERY and tok.pos_ == "ADJ":
            out.append(_span(doc, tok.i, tok.i + 1, "W5", f"puffery:{lem}",
                             "evaluative adjective", "delete it, or state the fact that earns it"))
        elif lem in lx.EVALUATIVE_PLAIN and tok.pos_ == "ADJ":
            out.append(_span(doc, tok.i, tok.i + 1, "W5", f"evalplain:{lem}"))
        if lem in lx.AI_VOCABULARY or low in lx.AI_VOCABULARY:
            out.append(_span(doc, tok.i, tok.i + 1, "W5", f"ai_vocab:{lem}",
                             "stock word overrepresented in model output", "use the plain verb or adjective"))
    return out


def _first_word_tokens(sent):
    toks = [t for t in sent if not t.is_space]
    while toks and toks[0].is_punct and toks[0].text not in ("(",):
        toks = toks[1:]
    return toks


def discourse_markers(doc):
    out = []
    for sent in doc.sents:
        toks = _first_word_tokens(sent)
        if not toks:
            continue
        start = toks[0].idx
        rest = doc.text[start:sent.end_char].lower()
        for marker, kind in _DISCOURSE:
            if not rest.startswith(marker):
                continue
            after = rest[len(marker):len(marker) + 1]
            if after and (after.isalnum() or after in "'\u2019-"):
                continue
            n_tok = len(marker.split())
            last = toks[n_tok - 1] if len(toks) >= n_tok else toks[-1]
            nxt = toks[n_tok] if len(toks) > n_tok else None
            comma = nxt is not None and nxt.text == ","
            first = toks[0]
            if n_tok == 1:
                if marker in ("so",) and (nxt is not None and nxt.lower_ in ("that", "far", "much", "many", "long")):
                    break
                if marker in ("instead", "otherwise") and nxt is not None and nxt.lower_ in ("of", "than"):
                    break
                if marker in ("first", "second", "then", "now", "still", "yet", "right", "well", "plus", "finally",
                              "lastly", "regardless", "otherwise", "instead", "ok", "okay") and not comma and first.pos_ not in ("ADV", "INTJ", "CCONJ"):
                    break
                if marker == "now" and nxt is not None and nxt.lower_ == "that":
                    break
                if marker == "as" or (marker == "since"):
                    break
            if marker == "note that" and first.lower_ != "note":
                break
            if n_tok > 1 and nxt is not None and nxt.lower_ in ("to", "of"):
                break
            out.append(Finding("W6", f"{kind}:{marker}", start, last.idx + len(last.text),
                               "sentence-initial discourse marker",
                               "delete it; carry the relation with but, so or because only where it is not obvious"))
            break
    return out


def _is_expletive_it(tok):
    head = tok.head
    if tok.dep_ == "expl":
        return True
    if head.lemma_ not in _EXPLETIVE_HEADS:
        return False
    deps = {c.dep_ for c in head.children}
    if deps & {"ccomp", "xcomp", "csubj"}:
        return True
    for c in head.children:
        if c.dep_ in ("acomp", "attr") and {g.dep_ for g in c.children} & {"xcomp", "ccomp"}:
            return True
    return False


def _it_cleft(sent):
    toks = _first_word_tokens(sent)
    if len(toks) < 4 or toks[0].lower_ != "it" or toks[1].lemma_ != "be":
        return None
    be = toks[1]
    rel = [t for t in sent if t.lower_ in ("that", "who", "which") and be.i + 1 < t.i <= be.i + 9]
    if not rel:
        return None
    focus = [t for t in sent if be.i < t.i < rel[0].i and t.pos_ in ("NOUN", "PROPN", "PRON")
             and t.dep_ in ("attr", "nsubj", "pobj", "dobj", "compound", "npadvmod")]
    adj = [c for c in be.children if c.dep_ == "acomp" or (c.dep_ == "attr" and c.pos_ == "ADJ")]
    if focus and not adj and any(c.dep_ in ("relcl", "ccomp", "advcl") for c in sent if c.i > rel[0].i):
        return rel[0]
    return None


def _candidates(sent):
    return [t for t in sent if t.dep_ in ("nsubj", "nsubjpass", "dobj", "pobj", "attr", "dative")
            and t.pos_ in ("NOUN", "PROPN") and t.text not in PLACEHOLDERS | {"REF", "LINK"}]


def _finite_clauses(sent):
    n = 0
    for t in sent:
        if t.pos_ in ("VERB", "AUX") and (t.dep_ == "ROOT" or t.dep_ in CLAUSE_DEPS) and _is_finite(t):
            n += 1
    return n


def initial_anaphora(doc):
    out = []
    sents = list(doc.sents)
    for k, sent in enumerate(sents):
        toks = _first_word_tokens(sent)
        if not toks:
            continue
        t = toks[0]
        low = t.lower_
        if low in ("this", "that", "these", "those"):
            if t.dep_ == "det" or (len(toks) > 1 and toks[1].pos_ in ("NOUN", "PROPN", "ADJ") and t.head.i != t.i
                                   and t.head.pos_ in ("NOUN", "PROPN")):
                sub = "det"
            elif t.dep_ in ("nsubj", "nsubjpass"):
                sub = "pron_subject"
            else:
                sub = "pron_other"
        elif low == "it" and t.dep_ in ("nsubj", "nsubjpass", "expl"):
            sub = "it_expletive" if (_is_expletive_it(t) or _it_cleft(sent) is not None) else "it_ref"
        elif low in ("they", "such"):
            sub = "pron_other"
        else:
            continue
        unclear = False
        if sub in ("pron_subject", "it_ref") and k > 0:
            prev = sents[k - 1]
            cands = _candidates(prev)
            if sub == "it_ref":
                unclear = len({c.lemma_.lower() for c in cands if c.tag_ in ("NN", "NNP")}) >= 2
            else:
                unclear = _finite_clauses(prev) >= 3 or len(cands) >= 4
        out.append(_span(doc, t.i, t.i + 1, "W7", sub + (":unclear" if unclear else ""),
                         "sentence-initial pronoun with more than one possible antecedent" if unclear else "",
                         "repeat the noun: `this check`, `the timer`" if unclear else ""))
    return out


def vague_quantifiers(doc):
    out = []
    used = set()
    for sent in doc.sents:
        for m in _MULTI_QUANT_RX.finditer(sent.text):
            a = sent.start_char + m.start()
            b = sent.start_char + m.end()
            span = doc.char_span(a, b, alignment_mode="expand")
            if span is None:
                continue
            used.update(range(span.start, span.end))
            out.append(Finding("W8", f"q:{m.group(0).lower()}", a, b, "vague quantifier", "give the number if it is known"))
    for tok in doc:
        low = tok.lower_
        if tok.i in used or low not in _SINGLE_QUANT:
            continue
        if low == "certain" and not (tok.pos_ == "ADJ" and tok.head.tag_ == "NNS"):
            continue
        if low in ("some", "most", "many", "few", "several", "various", "numerous", "multiple", "countless") and tok.pos_ not in ("DET", "ADJ", "PRON", "NOUN"):
            continue
        if low == "most" and tok.dep_ == "advmod":
            continue
        out.append(_span(doc, tok.i, tok.i + 1, "W8", f"q:{low}", "vague quantifier", "give the number if it is known"))
    return out


def passives(doc):
    out = []
    for tok in doc:
        aux = [c for c in tok.children if c.dep_ == "auxpass"]
        if not aux:
            continue
        agentive = any(c.dep_ == "agent" for c in tok.children)
        if agentive:
            sub = "agentive"
        elif aux[0].lemma_ == "get":
            sub = "get"
        elif tok.lemma_.lower() in lx.STATIVE_PARTICIPLES:
            sub = "stative"
        else:
            sub = "agentless"
        start = min(c.i for c in aux)
        note = "agentless passive: who does it?" if sub == "agentless" else ""
        rewrite = "name the actor as subject: `qubesd removes the rule`" if sub == "agentless" else ""
        out.append(_span(doc, start, tok.i + 1, "S3", sub, note, rewrite))
    return out


def clefts_existentials(doc):
    out = []
    for sent in doc.sents:
        toks = _first_word_tokens(sent)
        if len(toks) < 3:
            continue
        t0 = toks[0]
        if t0.lower_ == "it" and toks[1].lemma_ == "be":
            be = toks[1]
            rel = _it_cleft(sent)
            if rel is not None:
                out.append(Finding("S9", "it_cleft", t0.idx, rel.idx + len(rel.text), "it-cleft",
                                   "make the focused phrase the subject: `The timer fails`"))
                continue
            adj = [c for c in be.children if c.dep_ == "acomp" or (c.dep_ == "attr" and c.pos_ == "ADJ")]
            if _is_expletive_it(t0):
                pred = adj[0] if adj else None
                sub = f"extraposition:{pred.lemma_.lower()}" if pred is not None else "extraposition"
                end = pred if pred is not None else be
                out.append(Finding("S9", sub, t0.idx, end.idx + len(end.text), "extraposed subject",
                                   "state the clause directly: `It is worth noting that X` -> `X`"))
                continue
        if t0.lower_ == "what" and any(t.lemma_ == "be" and t.dep_ == "ROOT" for t in sent):
            root = [t for t in sent if t.dep_ == "ROOT"][0]
            if any(c.dep_ == "csubj" for c in root.children):
                out.append(Finding("S9", "wh_cleft", t0.idx, root.idx + len(root.text), "wh-cleft",
                                   "say it directly: `What this does is X` -> `This does X`"))
                continue
        for t in sent:
            if t.dep_ == "expl" and t.lower_ == "there":
                head = t.head
                np = [c for c in head.children if c.dep_ in ("attr", "nsubj") and c.i > t.i]
                rel = bool(np) and any(c.dep_ in ("relcl", "acl") for c in np[0].children)
                sub = "existential_rel" if rel else "existential"
                end = np[0] if np else head
                out.append(Finding("S9", sub, t.idx, end.idx + len(end.text),
                                   "existential with a relative clause" if rel else "",
                                   "make the noun the subject: `There is a check that drops X` -> `A check drops X`" if rel else ""))
                break
    return out


def _verb_form(tok, verbs):
    low = tok.lower_
    if not verbs:
        return False
    if low.endswith(("ing", "ed")) or (low.endswith("s") and not low.endswith("ss")):
        return bool(_verb_candidates(low) - {low} & verbs)
    return False


def noun_stacks(doc, verbs=None):
    out = []
    i = 0
    n = len(doc)
    while i < n:
        j = i
        while j < n and doc[j].pos_ in ("NOUN", "PROPN") and doc[j].text not in PLACEHOLDERS and not doc[j].is_punct:
            j += 1
        run = doc[i:j]
        if len(run) >= 3:
            linked = all(t.dep_ == "compound" and i <= t.head.i < j for t in run[:-1])
            common = (all(t.pos_ == "NOUN" for t in run) and not any(t.text.isupper() and len(t.text) > 1 for t in run)
                      and not any(_verb_form(t, verbs) for t in run) and not run[0].is_sent_start
                      and run[-1].dep_ in ("nsubj", "nsubjpass", "dobj", "pobj", "attr", "appos", "conj", "dative", "oprd"))
            if linked:
                sub = ("common" if common else "proper") + (str(len(run)) if len(run) < 4 else "4+")
                out.append(_span(doc, i, j, "S10", sub, f"stack of {len(run)} nouns" if common else "",
                                 "unpack it with a verb or a preposition: `the timer that expires the firewall rule`" if common else ""))
        i = j + 1 if j > i else i + 1
    return out


def _is_finite(t):
    if t.tag_ in ("VBZ", "VBP", "VBD", "MD"):
        return True
    for c in t.children:
        if c.dep_ in ("aux", "auxpass") and c.tag_ in ("VBZ", "VBP", "VBD", "MD"):
            return True
    if t.tag_ == "VB" and t.dep_ in ("ROOT", "conj") and not any(c.dep_ in ("aux", "auxpass", "nsubj", "nsubjpass") for c in t.children):
        return True
    return False


def clause_heads(sent):
    heads = []
    for t in sent:
        if t.pos_ not in ("VERB", "AUX"):
            continue
        if t.dep_ == "ROOT":
            heads.append(t)
        elif t.dep_ in SUB_DEPS or t.dep_ == "parataxis":
            heads.append(t)
        elif t.dep_ == "conj" and t.head.pos_ in ("VERB", "AUX"):
            heads.append(t)
    return heads


def sentence_shape(sent):
    heads = clause_heads(sent)
    depth = 0
    for h in heads:
        d, t = 0, h
        while t.dep_ != "ROOT" and t.head is not t:
            if t.dep_ in SUB_DEPS:
                d += 1
            t = t.head
        depth = max(depth, d)
    toks = _first_word_tokens(sent)
    fronted_clause = bool(toks) and toks[0].lower_ in SUBORDINATORS and toks[0].dep_ in ("mark", "advmod") and toks[0].head.dep_ == "advcl"
    root = [t for t in sent if t.dep_ == "ROOT"]
    subj_len = 0
    if root:
        subj = [c for c in root[0].children if c.dep_ in ("nsubj", "nsubjpass", "csubj")]
        if subj:
            subj_len = len(words(subj[0].subtree))
    return {
        "words": len(words(sent)),
        "clauses": len(heads),
        "finite": sum(1 for h in heads if _is_finite(h)),
        "depth": depth,
        "fronted_clause": fronted_clause,
        "subject_words": subj_len,
    }


def long_sentences(doc, max_words=35, max_clauses=6, clause_min_words=25):
    out = []
    for sent in doc.sents:
        s = sentence_shape(sent)
        reasons = []
        if s["words"] > max_words:
            reasons.append(f"{s['words']} words")
        if s["clauses"] >= max_clauses and s["words"] > clause_min_words:
            reasons.append(f"{s['clauses']} clauses")
        if reasons:
            a, b = bounds(sent)
            out.append(Finding("S6", "long", a, b, "; ".join(reasons),
                               "split after the main clause; one proposition per sentence"))
    return out


def dashes_semicolons(doc):
    out = []
    for sent in doc.sents:
        text = sent.text
        dashes = []
        for m in _DASH_RX.finditer(text):
            kind = {"em": "em_dash", "en": "en_dash", "dbl": "double_hyphen", "sp": "spaced_hyphen"}[m.lastgroup]
            a = sent.start_char + m.start()
            dashes.append(a)
            out.append(Finding("S11", kind, a, sent.start_char + m.end(), "dash used as punctuation",
                               "use a full stop, a comma or parentheses"))
        if len(dashes) >= 2:
            out.append(Finding("S11", "dash_pair", dashes[0], dashes[-1] + 1, "dash interruption",
                               "move the aside into its own sentence"))
        for m in _SEMI_RX.finditer(text):
            left, right = text[:m.start()], text[m.end():]
            if len(left.split()) >= 2 and len(right.split()) >= 2:
                out.append(Finding("S6", "semicolon", sent.start_char + m.start(), sent.start_char + m.end(),
                                   "clauses chained with a semicolon", "end the sentence at the semicolon"))
    return out


def parentheses(doc):
    out = []
    for sent in doc.sents:
        stack = []
        opened = None
        n = 0
        text = sent.text
        for k, ch in enumerate(text):
            if ch == "(":
                call = k > 0 and not (text[k - 1].isspace() or text[k - 1] in "\"'[")
                if not call:
                    if "aside" in stack:
                        out.append(Finding("S11", "nested_parenthesis", sent.start_char + opened, sent.start_char + k + 1,
                                           "nested brackets", "move the inner aside into its own sentence"))
                    else:
                        opened = k
                        n += 1
                stack.append("call" if call else "aside")
            elif ch == ")" and stack:
                stack.pop()
        a, b = bounds(sent)
        if n >= 2:
            out.append(Finding("S11", "two_parentheticals", a, b,
                               f"{n} parentheticals in one sentence", "keep one, move the rest out"))
        elif n == 1:
            out.append(Finding("S11", "parenthetical", a, b))
    return out


def negations(doc):
    out = []
    for sent in doc.sents:
        negs = []
        for t in sent:
            if t.dep_ == "neg" or t.lower_ in ("no", "none", "nothing", "nobody", "nowhere", "neither", "nor", "never", "without", "cannot"):
                if t.lower_ == "no" and t.pos_ == "INTJ":
                    continue
                negs.append(t)
                out.append(_span(doc, t.i, t.i + 1, "S8", "negator"))
        heads = {}
        for t in negs:
            h = t.head
            while h.dep_ in ("aux", "auxpass", "neg") and h.head is not h:
                h = h.head
            heads.setdefault(h.i, []).append(t)
        for h, ts in heads.items():
            if len(ts) >= 2:
                out.append(_span(doc, min(x.i for x in ts), max(x.i for x in ts) + 1, "S8", "double_negation",
                                 "two negators in one clause", "use the positive form"))
    return out


def contractions(doc):
    out = []
    for t in doc:
        low = t.lower_.replace("\u2019", "'")
        if low == "n't" or (low.startswith("'") and low in ("'s", "'re", "'ve", "'ll", "'d", "'m") and t.tag_ != "POS"):
            out.append(_span(doc, t.i, t.i + 1, "T5", f"contraction:{low}"))
    return out


def pronouns(doc):
    out = []
    for t in doc:
        if t.pos_ != "PRON" and t.tag_ not in ("PRP", "PRP$"):
            continue
        low = t.lower_
        for person, forms in lx.PRONOUNS.items():
            if low in forms:
                out.append(_span(doc, t.i, t.i + 1, "W10", person))
                break
    return out


def abstract_nouns(doc):
    out = []
    for t in doc:
        if t.pos_ == "NOUN" and t.lemma_.lower() in lx.ABSTRACT_HYPERNYMS and any(
                c.dep_ == "det" and c.lower_ in ("the", "this", "that", "these", "those") for c in t.children):
            out.append(_span(doc, t.i, t.i + 1, "W1", f"hypernym:{t.lemma_.lower()}", "abstract hypernym",
                             "name the function, file, service or qube type"))
    return out


_SELF_NOUNS = frozenset({"pr", "change", "commit", "patch", "series", "fix", "mr", "patchset", "branch"})


def self_reference(doc):
    out = []
    for sent in doc.sents:
        toks = _first_word_tokens(sent)
        if len(toks) < 3 or toks[0].lower_ not in ("this", "the"):
            continue
        k = 1
        if toks[1].lower_ == "pull" and toks[2].lower_ == "request":
            k = 2
        elif toks[1].lower_ not in _SELF_NOUNS:
            continue
        nxt = toks[k + 1] if len(toks) > k + 1 else None
        if toks[0].lower_ == "this" or (nxt is not None and nxt.pos_ in ("VERB", "AUX")):
            out.append(_span(doc, toks[0].i, toks[k].i + 1, "T6", "self_reference", "text describes itself",
                             "state what changes: `qubesd now refuses X`"))
    return out


def heavy_subjects(doc, min_words=8):
    out = []
    for sent in doc.sents:
        for root in (t for t in sent if t.dep_ == "ROOT"):
            for subj in root.children:
                if subj.dep_ not in ("nsubj", "nsubjpass", "csubj", "csubjpass"):
                    continue
                toks = sorted(subj.subtree, key=lambda t: t.i)
                n = len(words(toks))
                if n >= min_words:
                    out.append(_span(doc, toks[0].i, toks[-1].i + 1, "S2", "heavy_subject",
                                     f"subject of {n} words before the verb",
                                     "start with a short subject; move the detail after the verb or into its own sentence"))
    return out


_FRAMING_WORDS = frozenset({"currently", "previously", "today", "during", "with", "without", "on", "in", "for",
                            "after", "before", "by", "under", "at", "from"})


def framing_opener(doc):
    sents = [s for s in doc.sents if words(s)]
    if not sents:
        return []
    s = sents[0]
    toks = _first_word_tokens(s)
    if not toks or toks[0].lower_ not in _FRAMING_WORDS:
        return []
    comma = next((t for t in toks[:18] if t.text == ","), None)
    root = [t for t in s if t.dep_ == "ROOT"]
    if comma is None or not root or comma.i > root[0].i:
        return []
    return [_span(doc, toks[0].i, comma.i + 1, "T1", "framing_opener",
                  "the text opens with a framing phrase, not with its main point",
                  "lead with the main clause (what breaks or what changes), then the condition")]


def possessives(doc):
    out = []
    for sent in doc.sents:
        poss = [t for t in sent if t.tag_ == "POS" and t.head.i != t.i]
        for t in poss:
            owner = t.head
            if owner.text in PLACEHOLDERS:
                out.append(_span(doc, owner.i, t.i + 1, "W12", "identifier", "possessive on a code identifier",
                                 "use a compound or `of`: `qubesd's handler` -> `the handler in qubesd`"))
            else:
                out.append(_span(doc, owner.i, t.i + 1, "W12", "possessive"))
        if len(poss) >= 2:
            a, b = bounds(sent)
            out.append(Finding("W12", "chain", a, b, f"{len(poss)} possessives in one sentence",
                               "keep one; turn the rest into `of` phrases or compounds"))
    return out


def code_density(doc, limit=3):
    out = []
    for sent in doc.sents:
        n = sum(1 for t in sent if t.text == "CODE")
        if n >= limit:
            a, b = bounds(sent)
            out.append(Finding("W11", "code_dense", a, b,
                               f"{n} code identifiers in one sentence", "name the behaviour in words; keep one identifier"))
    return out


def phatic(doc):
    out = []
    sents = [s for s in doc.sents if words(s)]
    if not sents:
        return out
    first, last = sents[0], sents[-1]
    toks = _first_word_tokens(first)
    if toks:
        m = _OPENER_RX.match(doc.text[toks[0].idx:first.end_char])
        if m:
            out.append(Finding("T5", f"opener:{m.group(0).lower()}", toks[0].idx, toks[0].idx + m.end(),
                               "phatic opener", "start with the answer or the decision"))
    if len(sents) > 1 or not out:
        m = _CLOSER_RX.search(last.text)
        if m:
            out.append(Finding("T5", f"closer:{m.group(0).lower()}", last.start_char + m.start(), last.start_char + m.end(),
                               "phatic closer", "stop at the last fact"))
    return out


FIRST_SENTENCE_TYPES = ("phatic", "reference", "question", "verdict", "self_reference", "first_person", "request",
                        "framing_clause", "problem", "change", "statement", "fragment")
_VERDICT_RX = re.compile(r"^(?:lgtm|yes|no|nope|yep|right|indeed|agreed|correct|true|exactly|makes sense|looks good|"
                         r"good idea|done|fixed|ack|nack|\+1|ok\b|okay\b|sure\b|i agree)", re.I)
_PROBLEM_RX = re.compile(r"\b(?:fails?|failed|failing|breaks?|broke|broken|crash(?:es|ed)?|hangs?|hung|doesn'?t|does not|"
                         r"don'?t|do not|can'?t|cannot|won'?t|isn'?t|is not|aren'?t|no longer|error|errors|wrong|missing|"
                         r"leaks?|leaked|stuck|freezes?|froze|unable|never|lost|loses|ignores?|ignored|instead of)\b", re.I)
_CHANGE_VERBS = frozenset("""
add fix remove make use allow update implement introduce support change move drop avoid prevent handle rework refactor
switch replace convert enable disable rename extend improve simplify clean split merge restore revert set unset skip
ensure keep stop start let teach export import expose hide show check validate reject refuse accept
""".split())


def first_sentence_type(doc):
    sents = [s for s in doc.sents if words(s)]
    if not sents:
        return "empty"
    s = sents[0]
    toks = _first_word_tokens(s)
    text = doc.text[toks[0].idx:s.end_char].strip() if toks else s.text.strip()
    low = text.lower()
    w = words(s)
    if _OPENER_RX.match(low):
        return "phatic"
    if all(t.text in ("REF", "LINK") or t.lower_ in ("see", "fixes", "fix", "related", "to", "and", "requires", "follow", "up", "for") for t in w):
        return "reference"
    if text.rstrip().endswith("?"):
        return "question"
    if _VERDICT_RX.match(low):
        return "verdict"
    if _SELF_REF_RX.match(low):
        return "self_reference"
    if toks and toks[0].lower_ in ("i", "we", "my", "our", "i'm", "i've", "i'd", "we're", "we've"):
        return "first_person"
    if toks and toks[0].lower_ in _CHANGE_VERBS and toks[0].dep_ not in ("nsubj", "nsubjpass"):
        root = [t for t in s if t.dep_ == "ROOT"]
        if toks[0].dep_ == "ROOT" or toks[0].tag_ == "VB" or (root and root[0].pos_ not in ("VERB", "AUX")):
            return "change"
    if toks and (toks[0].lower_ in ("please", "let's") or (toks[0].tag_ == "VB" and toks[0].dep_ == "ROOT")):
        root = toks[0]
        if root.lower_ in ("please", "let's") or root.lemma_.lower() not in _CHANGE_VERBS:
            return "request"
        return "change"
    if toks and (toks[0].lower_ in SUBORDINATORS or toks[0].lower_ in ("currently", "previously", "now", "right", "until", "in", "on", "with", "during", "after", "before", "for", "by", "at")):
        if any(t.text == "," for t in s):
            return "framing_clause"
    if not any(t.pos_ in ("VERB", "AUX") for t in s):
        return "fragment"
    if _PROBLEM_RX.search(low):
        return "problem"
    root = [t for t in s if t.dep_ == "ROOT"]
    if root and root[0].lemma_.lower() in _CHANGE_VERBS:
        return "change"
    return "statement"


def _verb_candidates(word):
    w = word.lower()
    cands = {w}
    if w.endswith("ied"):
        cands.add(w[:-3] + "y")
    if w.endswith("ed"):
        cands.update({w[:-2], w[:-1]})
        if len(w) > 4 and w[-3] == w[-4]:
            cands.add(w[:-3])
    if w.endswith("ies"):
        cands.add(w[:-3] + "y")
    if w.endswith("es"):
        cands.update({w[:-2], w[:-1]})
    if w.endswith("s"):
        cands.add(w[:-1])
    if w.endswith("ing"):
        cands.update({w[:-3], w[:-3] + "e"})
        if len(w) > 5 and w[-4] == w[-5]:
            cands.add(w[:-4])
    if w in lx.IRREGULAR_PAST:
        cands.add(lx.IRREGULAR_PAST[w])
    return cands


_SUBJECT_SKIP = frozenset({"don't", "dont", "never", "always", "also", "only", "just", "properly", "correctly",
                           "explicitly", "really", "actually", "partially", "fully", "temporarily", "silently",
                           "automatically", "consistently", "finally", "please"})
_NP_STARTERS = lx.COMMIT_NOUN_STARTERS | {"the", "a", "an", "this", "these", "some", "all", "new", "misc", "minor",
                                         "more", "less", "proper", "initial", "missing", "better", "various"}


def commit_subject_mood(subject, verbs):
    s = (subject or "").strip()
    if not s:
        return "empty", ""
    if _FORMULAIC_RX.match(s):
        return "formulaic", s.split()[0]
    body = _PREFIX_RX.sub("", s, count=1).strip()
    body = _PREFIX_RX.sub("", body, count=1).strip()
    toks = list(re.finditer(r"[A-Za-z][A-Za-z'\u2019-]*", body))
    k = 0
    while k < len(toks) - 1 and (toks[k].group(0).lower().replace("\u2019", "'") in _SUBJECT_SKIP
                                 or (toks[k].group(0).lower() == "do" and toks[k + 1].group(0).lower() == "not")):
        k += 2 if toks[k].group(0).lower() == "do" else 1
    if not toks:
        return "other", ""
    w = toks[k].group(0)
    low = w.lower()
    head = low.rsplit("-", 1)[-1] if "-" in low else low
    nxt = toks[k + 1].group(0).lower() if len(toks) > k + 1 else ""
    if low in _NP_STARTERS and (low not in verbs or nxt in lx.NOUN_FIRST_AFTER or not nxt):
        return "noun_phrase", w
    if head in verbs and not head.endswith(("ed", "ing")) and head not in lx.IRREGULAR_PAST:
        if head.endswith("s") and not head.endswith("ss") and head[:-1] in verbs:
            return "third_person", w
        return "imperative", w
    if head.endswith("ing") and _verb_candidates(head) & verbs - {head}:
        return "gerund", w
    if (head.endswith("ed") or head in lx.IRREGULAR_PAST) and _verb_candidates(head) & verbs - {head}:
        return "past", w
    if head.endswith("s") and _verb_candidates(head) & verbs - {head}:
        return "third_person", w
    return "unknown", w


def commit_subject(subject, verbs):
    mood, word = commit_subject_mood(subject, verbs)
    if mood in ("imperative", "formulaic", "empty", "unknown", "other"):
        return []
    s = subject or ""
    i = s.find(word) if word else 0
    rewrites = {
        "past": "imperative: `Fixed crash` -> `Fix crash`",
        "third_person": "imperative: `Fixes crash` -> `Fix crash`",
        "gerund": "imperative: `Fixing crash` -> `Fix crash`",
        "noun_phrase": "start with the verb: `Crash on resume` -> `Fix crash on resume`",
        "other": "start with an imperative verb",
    }
    return [Finding("S5", mood, max(i, 0), max(i, 0) + len(word or s), "commit subject is not imperative", rewrites[mood])]
