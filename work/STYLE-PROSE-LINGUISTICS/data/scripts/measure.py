import argparse
import bisect
import collections
import functools
import gzip
import json
import multiprocessing as mp
import os
import re
import sys

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")))

from detectors import checks  # noqa: E402
from detectors import lexicon as lx  # noqa: E402
from detectors.nlp import load  # noqa: E402
from detectors.prose import PLACEHOLDERS, clean  # noqa: E402

VERBS_FILE = os.path.join(os.path.dirname(checks.__file__), "data", "verbs.txt")
VERBS = frozenset(open(VERBS_FILE, encoding="utf-8").read().split()) if os.path.exists(VERBS_FILE) else frozenset()
FINDERS = (
    checks.nominalizations, checks.light_verbs, checks.hedges, checks.intensifiers, checks.discourse_markers,
    checks.initial_anaphora, checks.vague_quantifiers, checks.passives, checks.clefts_existentials,
    functools.partial(checks.noun_stacks, verbs=VERBS), checks.long_sentences, checks.dashes_semicolons,
    checks.parentheses, checks.negations,
    checks.contractions, checks.pronouns, checks.abstract_nouns, checks.self_reference, checks.code_density,
    checks.phatic, checks.heavy_subjects, checks.framing_opener, checks.possessives,
)
STOP = set("the a an and or of to in on for with is are was were be this that it as by at from not no".split())
TERM_RX = {k: re.compile(r"\b(?:" + "|".join(re.escape(f) for f in sorted(v, key=len, reverse=True)) + r")\b")
           for k, v in lx.QUBES_TERMS.items()}
PUNCT_RX = {
    "colon": re.compile(r":(?!//)"), "semicolon": re.compile(r";"), "exclamation": re.compile(r"!"),
    "question": re.compile(r"\?"), "ellipsis": re.compile(r"\.\.\.|\u2026"), "em_dash": re.compile("\u2014"),
    "en_dash": re.compile("\u2013"), "eg_ie": re.compile(r"\b(?:e\.g\.|i\.e\.)", re.I),
    "etc": re.compile(r"\betc\b", re.I),
}
_FULL_FORMS_RX = re.compile(r"\b(?:do|does|did|is|are|was|were|has|have|had|could|would|should|will|can) not\b|\bcannot\b|"
                            r"\b(?:it|that|there|what) is\b|\b(?:i|we|you|they) (?:am|are|have|will|would)\b", re.I)


def tense_aspect(sent):
    out = []
    for h in checks.clause_heads(sent):
        auxes = sorted((c for c in h.children if c.dep_ in ("aux", "auxpass")), key=lambda c: c.i)
        fin = auxes[0] if auxes else h
        has_subj = any(c.dep_ in ("nsubj", "nsubjpass", "expl", "csubj") for c in h.children)
        perfect = h.tag_ == "VBN" and any(c.lemma_ == "have" and c.dep_ == "aux" for c in auxes)
        progressive = h.tag_ == "VBG" and any(c.lemma_ == "be" and c.dep_ == "aux" for c in auxes)
        if fin.tag_ == "MD":
            cat = "will" if checks._modal_lemma(fin) in ("will", "shall") else "modal"
        elif fin.tag_ in ("VBZ", "VBP"):
            cat = "present"
        elif fin.tag_ == "VBD":
            cat = "past"
        elif fin.tag_ == "VB" and h.dep_ in ("ROOT", "conj") and not has_subj and not auxes:
            cat = "imperative"
        else:
            continue
        if cat in ("present", "past"):
            cat += "_perfect" if perfect else "_progressive" if progressive else "_simple"
        out.append(cat)
    return out


def mood(sent):
    toks = checks._first_word_tokens(sent)
    if sent.text.rstrip().endswith("?"):
        return "interrogative"
    roots = [t for t in sent if t.dep_ == "ROOT"]
    if roots:
        r = roots[0]
        no_subj = not any(c.dep_ in ("nsubj", "nsubjpass", "expl", "csubj") for c in r.children)
        no_aux = not any(c.dep_ in ("aux", "auxpass") for c in r.children)
        if (r.tag_ == "VB" and no_subj and no_aux) or (toks and toks[0].lower_ in ("please", "let's")):
            return "imperative"
    if any(checks._is_finite(h) for h in checks.clause_heads(sent)):
        return "declarative"
    return "fragment"


def content_lemmas(span):
    return {t.lemma_.lower() for t in span if t.pos_ in ("NOUN", "PROPN", "VERB", "ADJ") and t.text not in PLACEHOLDERS
            and len(t.text) > 2}


def theme_link(prev, sent):
    roots = [t for t in sent if t.dep_ == "ROOT"]
    if not roots:
        return "none"
    subj = [c for c in roots[0].children if c.dep_ in ("nsubj", "nsubjpass")]
    if not subj:
        return "none"
    s = subj[0]
    if s.tag_ in ("PRP",) or (s.lower_ in ("this", "that", "these", "those") and s.dep_ in ("nsubj", "nsubjpass")):
        return "pronoun"
    lem = content_lemmas(s.subtree)
    if not lem:
        return "none"
    return "linked" if lem & content_lemmas(prev) else "new"


def list_class(tok):
    if tok.tag_ == "VB":
        return "base_verb"
    if tok.tag_ in ("VBZ", "VBD", "VBN", "VBG", "VBP"):
        return "other_verb"
    if tok.pos_ in ("DET", "NOUN", "PROPN", "ADJ", "NUM", "PRON") or tok.text in PLACEHOLDERS:
        return "noun_phrase"
    return "other"


def title_words(title):
    return {w for w in re.findall(r"[a-z][a-z0-9_-]{2,}", title.lower()) if w not in STOP}


def analyse(unit, nlp_doc, prose):
    doc = nlp_doc
    sents = [s for s in doc.sents if checks.words(s)]
    findings = []
    for f in FINDERS:
        findings.extend(f(doc))
    starts = [s.start_char for s in sents]
    per_sent = collections.defaultdict(list)
    counts = collections.Counter()
    for fd in findings:
        key = f"{fd.code}:{fd.sub}"
        counts[key] += 1
        k = bisect.bisect_right(starts, fd.start) - 1
        if k >= 0:
            per_sent[k].append(key)
    paras = []
    pos = 0
    for chunk in prose.text.split("\n\n"):
        paras.append((pos, pos + len(chunk)))
        pos += len(chunk) + 2
    item_paras = {i for i, (a, b) in enumerate(paras) if a in set(prose.list_item_starts)}
    para_starts = [a for a, _ in paras]
    sent_rows = []
    item_first = []
    n_words = 0
    seen_item_paras = set()
    for k, s in enumerate(sents):
        shape = checks.sentence_shape(s)
        n_words += shape["words"]
        p = bisect.bisect_right(para_starts, s.start_char) - 1
        in_item = p in item_paras
        if in_item and p not in seen_item_paras:
            seen_item_paras.add(p)
            toks = checks._first_word_tokens(s)
            if toks:
                item_first.append(list_class(toks[0]))
        codes = list(per_sent.get(k, []))
        for ta in tense_aspect(s):
            codes.append(f"TA:{ta}")
            counts[f"TA:{ta}"] += 1
        md = mood(s)
        codes.append(f"MOOD:{md}")
        counts[f"MOOD:{md}"] += 1
        if k > 0:
            th = theme_link(sents[k - 1], s)
            codes.append(f"THEME:{th}")
            counts[f"THEME:{th}"] += 1
        a, b = prose.orig_span(*checks.bounds(s))
        sent_rows.append({
            "id": unit["id"], "k": k, "group": unit["group"], "type": unit["type"], "url": unit["url"],
            "w": shape["words"], "cl": shape["clauses"], "fin": shape["finite"], "dep": shape["depth"],
            "fr": shape["fronted_clause"], "sw": shape["subject_words"], "li": in_item, "codes": codes,
            "text": s.text.strip()[:600], "orig": unit["raw"][a:b][:600],
        })
    for t in doc:
        if t.is_punct or t.is_space:
            continue
        counts["POS:CODE" if t.text in PLACEHOLDERS else f"POS:{t.pos_}"] += 1
        if t.tag_ == "TO" and t.head.pos_ in ("VERB", "AUX") and t.dep_ == "aux":
            counts["LEX:to_infinitive"] += 1
        elif t.tag_ == "POS":
            counts["LEX:possessive_s"] += 1
        elif t.lower_ == "and" and t.pos_ == "CCONJ":
            counts["LEX:and"] += 1
        if t.pos_ == "NUM" or t.like_num:
            counts["LEX:number"] += 1
    low = prose.text.lower()
    punct = {k: len(rx.findall(prose.text)) for k, rx in PUNCT_RX.items()}
    terms = {k: len(rx.findall(low)) for k, rx in TERM_RX.items()}
    lemmas = collections.Counter(
        f"{t.lemma_.lower()}|{t.pos_}" for t in doc if not t.is_punct and not t.is_space and t.text not in PLACEHOLDERS)
    parallel = None
    if len(item_first) >= 3:
        top = collections.Counter(item_first).most_common(1)[0][1]
        parallel = top / len(item_first) >= 0.8
    title_repeat = None
    if unit.get("title") and sents and unit["type"] in ("pr_description", "issue_body"):
        tw = title_words(unit["title"])
        if tw:
            title_repeat = len(tw & title_words(sents[0].text)) / len(tw) >= 0.6
    row = {
        "id": unit["id"], "group": unit["group"], "type": unit["type"], "repo": unit["repo"], "author": unit["author"],
        "url": unit["url"], "created": unit["created"], "n_words": n_words, "n_sents": len(sents),
        "flags": prose.flags, "first_type": checks.first_sentence_type(doc), "punct": punct, "terms": terms,
        "full_forms": len(_FULL_FORMS_RX.findall(prose.text)), "list_parallel": parallel, "title_repeat": title_repeat,
        "counts": dict(counts),
    }
    return row, sent_rows, lemmas


def subject_row(unit):
    s = unit["raw"].strip().splitlines()[0] if unit["raw"].strip() else ""
    prefix = bool(re.match(lx.COMMIT_PREFIX_RX, s))
    return {
        "id": unit["id"], "group": unit["group"], "type": unit["type"], "repo": unit["repo"], "author": unit["author"],
        "url": unit["url"], "created": unit["created"], "subject": s, "chars": len(s),
        "words": len(s.split()), "prefix": prefix, "final_period": s.endswith("."),
        "first_upper": bool(re.match(r"^(?:\S+:\s+)?[A-Z]", s)),
    }


SUMMARY_RX = re.compile(r"^#{2,4}\s*Brief summary\s*$(?P<body>.*?)(?=^#{2,4}\s|\Z)", re.S | re.M | re.I)


def summary_first_type(nlp, raw):
    m = SUMMARY_RX.search((raw or "").replace("\r\n", "\n"))
    if not m:
        return None
    prose = clean(m.group("body"))
    if len(prose.text.split()) < 2:
        return "empty"
    return checks.first_sentence_type(nlp(prose.text))


def work(batch):
    nlp = load()
    rows, sent_rows, lemmas = [], [], collections.defaultdict(collections.Counter)
    todo = []
    for u in batch:
        if u["type"] == "commit_subject":
            rows.append(subject_row(u))
            continue
        prose = clean(u["raw"], kind=u["kind"])
        if len(prose.text.split()) < 2:
            rows.append({"id": u["id"], "group": u["group"], "type": u["type"], "repo": u["repo"], "author": u["author"],
                         "url": u["url"], "created": u["created"], "n_words": 0, "n_sents": 0, "flags": prose.flags,
                         "first_type": "empty", "counts": {}})
            continue
        todo.append((u, prose))
    for (u, prose), doc in zip(todo, nlp.pipe((p.text for _, p in todo), batch_size=32)):
        row, srows, lem = analyse(u, doc, prose)
        if u["type"] == "issue_body":
            row["first_type_summary"] = summary_first_type(nlp, u["raw"])
        rows.append(row)
        sent_rows.extend(srows)
        lemmas[f"{u['group']}|{u['type']}"].update(lem)
    return rows, sent_rows, {k: dict(v) for k, v in lemmas.items()}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("units")
    ap.add_argument("outdir")
    ap.add_argument("--workers", type=int, default=6)
    ap.add_argument("--limit", type=int, default=0)
    args = ap.parse_args()
    os.makedirs(args.outdir, exist_ok=True)
    units = []
    with open(args.units, encoding="utf-8") as f:
        for line in f:
            u = json.loads(line)
            if u["group"] in (None, "unmapped"):
                continue
            units.append(u)
    if args.limit:
        units = units[: args.limit]
    units.sort(key=lambda u: -len(u["raw"]))
    batches = [units[i::400] for i in range(400)]
    lemma_total = collections.defaultdict(collections.Counter)
    n = 0
    with open(os.path.join(args.outdir, "texts.jsonl"), "w", encoding="utf-8") as ft, \
            gzip.open(os.path.join(args.outdir, "sentences.jsonl.gz"), "wt", encoding="utf-8") as fs, \
            mp.Pool(args.workers) as pool:
        for rows, sent_rows, lemmas in pool.imap_unordered(work, batches):
            for r in rows:
                ft.write(json.dumps(r, ensure_ascii=False) + "\n")
            for r in sent_rows:
                fs.write(json.dumps(r, ensure_ascii=False) + "\n")
            for k, v in lemmas.items():
                lemma_total[k].update(v)
            n += 1
            if n % 40 == 0:
                print(f"batches {n}/400", flush=True)
    with open(os.path.join(args.outdir, "lemmas.json"), "w", encoding="utf-8") as f:
        json.dump({k: dict(v) for k, v in lemma_total.items()}, f)
    print("done", flush=True)


if __name__ == "__main__":
    main()
