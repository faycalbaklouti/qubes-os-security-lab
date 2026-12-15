import argparse
import collections
import csv
import gzip
import json
import math
import os
import sys

import numpy as np
import pandas as pd

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")))

from detectors import checks  # noqa: E402
from detectors import lexicon as lx  # noqa: E402

GROUPS = ("maintainer", "regular", "user", "ai_other", "ours", "docs")
TYPES = ("commit_subject", "commit_body", "pr_description", "review_comment", "pr_reply", "issue_body",
         "issue_comment", "documentation")
POOLS = {
    "commit_body": ("commit_body",),
    "description": ("pr_description", "issue_body"),
    "conversation": ("review_comment", "pr_reply", "issue_comment"),
    "all_prose": ("commit_body", "pr_description", "review_comment", "pr_reply", "issue_body", "issue_comment"),
}
MIN_WORDS_AUC = 20


def q(xs, f):
    if not xs:
        return ""
    xs = sorted(xs)
    k = (len(xs) - 1) * f
    lo = int(k)
    hi = min(lo + 1, len(xs) - 1)
    return round(xs[lo] + (xs[hi] - xs[lo]) * (k - lo), 2)


def auc(pos, neg):
    if not pos or not neg:
        return ""
    ranks = pd.Series(list(pos) + list(neg)).rank(method="average").to_numpy()
    n1, n0 = len(pos), len(neg)
    r_pos = ranks[:n1].sum()
    return round(float((r_pos - n1 * (n1 + 1) / 2) / (n1 * n0)), 3)


def boot_ci(texts, key, n=500, seed=7):
    if not texts:
        return ("", "")
    rng = np.random.default_rng(seed)
    w = np.array([t["n_words"] for t in texts], dtype=float)
    c = np.array([t["_feat"].get(key, 0) for t in texts], dtype=float)
    idx = rng.integers(0, len(texts), size=(n, len(texts)))
    rates = 1000 * c[idx].sum(axis=1) / np.maximum(w[idx].sum(axis=1), 1)
    lo, hi = np.quantile(rates, [0.025, 0.975])
    return (round(float(lo), 3), round(float(hi), 3))


def families(counts):
    fam = collections.Counter()
    for k, v in counts.items():
        parts = k.split(":")
        fam[k] += v
        if len(parts) >= 3:
            fam[":".join(parts[:2]) + ":*"] += v
        fam[parts[0] + ":*"] += v
        if k.startswith("W7:") and k.endswith(":unclear"):
            fam["W7:unclear"] += v
        if k.startswith("W7:") and ":unclear" not in k:
            fam["W7:" + parts[1] + ":all"] += v
        elif k.startswith("W7:"):
            fam["W7:" + parts[1] + ":all"] += v
    return fam


def write_csv(path, rows, header):
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(header)
        for r in rows:
            w.writerow(r)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("mdir")
    ap.add_argument("outdir")
    ap.add_argument("--verbs-out", required=True)
    args = ap.parse_args()
    os.makedirs(args.outdir, exist_ok=True)

    lemmas = json.load(open(os.path.join(args.mdir, "lemmas.json"), encoding="utf-8"))
    verb_counts = collections.Counter()
    for k, c in lemmas.items():
        for lp, n in c.items():
            lem, pos = lp.rsplit("|", 1)
            if pos == "VERB" and lem.isalpha():
                verb_counts[lem] += n
    verbs = {v for v, n in verb_counts.items() if n >= 5}
    with open(args.verbs_out, "w", encoding="utf-8") as f:
        f.write("\n".join(sorted(verbs)) + "\n")

    texts = collections.defaultdict(list)
    subjects = collections.defaultdict(list)
    with open(os.path.join(args.mdir, "texts.jsonl"), encoding="utf-8") as f:
        for line in f:
            t = json.loads(line)
            if t["type"] == "commit_subject":
                t["mood"], t["first_word"] = checks.commit_subject_mood(t["subject"], verbs)
                subjects[t["group"]].append(t)
                continue
            t["_feat"] = families(t.get("counts", {}))
            fl = t.get("flags", {})
            t["_feat"]["X:inline_code"] = fl.get("inline_code", 0)
            for k, v in (t.get("punct") or {}).items():
                t["_feat"][f"P:{k}"] = v
            for k, v in (t.get("terms") or {}).items():
                t["_feat"][f"TERM:{k}"] = v
            t["_feat"]["X:full_forms"] = t.get("full_forms", 0)
            texts[(t["group"], t["type"])].append(t)

    sent_stats = collections.defaultdict(lambda: collections.defaultdict(list))
    with gzip.open(os.path.join(args.mdir, "sentences.jsonl.gz"), "rt", encoding="utf-8") as f:
        for line in f:
            s = json.loads(line)
            st = sent_stats[(s["group"], s["type"])]
            st["w"].append(s["w"])
            st["cl"].append(s["cl"])
            st["fin"].append(s["fin"])
            st["dep"].append(s["dep"])
            st["fr"].append(1 if s["fr"] else 0)
            st["sw"].append(s["sw"])
            st["li"].append(1 if s["li"] else 0)

    def pooled(group, pool):
        out = []
        for ty in POOLS.get(pool, (pool,)):
            out.extend(texts.get((group, ty), []))
        return out

    def sent_pooled(group, pool):
        st = collections.defaultdict(list)
        for ty in POOLS.get(pool, (pool,)):
            for k, v in sent_stats.get((group, ty), {}).items():
                st[k].extend(v)
        return st

    units = [(g, ty) for ty in TYPES if ty != "commit_subject" for g in GROUPS] + \
            [(g, p) for p in POOLS if p not in TYPES for g in GROUPS if g != "docs"]

    rate_rows = []
    keys = set()
    for ts in texts.values():
        for t in ts:
            keys.update(t["_feat"].keys())
    keys = sorted(keys)
    summary = {}
    for g, ty in units:
        ts = [t for t in pooled(g, ty) if t["n_words"] > 0]
        if not ts:
            continue
        n_words = sum(t["n_words"] for t in ts)
        n_sents = sum(t["n_sents"] for t in ts)
        st = sent_pooled(g, ty)
        n_fin = sum(st["fin"]) or 1
        tot = collections.Counter()
        has = collections.Counter()
        for t in ts:
            for k, v in t["_feat"].items():
                tot[k] += v
                if v:
                    has[k] += 1
        summary[(g, ty)] = {"texts": len(ts), "words": n_words, "sents": n_sents, "finite": n_fin, "tot": tot, "has": has}
        for k in keys:
            if not tot.get(k):
                continue
            rate_rows.append([ty, g, k, len(ts), n_words, n_sents, tot[k], round(1000 * tot[k] / n_words, 3),
                              round(100 * tot[k] / n_sents, 3) if n_sents else "", round(100 * tot[k] / n_fin, 3),
                              round(has[k] / len(ts), 4)])
    write_csv(os.path.join(args.outdir, "feature_rates.csv"), rate_rows,
              ["type", "group", "feature", "texts", "words", "sentences", "count", "per_1000_words",
               "per_100_sentences", "per_100_finite_clauses", "share_of_texts"])

    shape_rows = []
    for g, ty in units:
        st = sent_pooled(g, ty)
        if not st["w"]:
            continue
        w, cl, dep = st["w"], st["cl"], st["dep"]
        n = len(w)
        shape_rows.append([
            ty, g, n, q(w, .1), q(w, .25), q(w, .5), q(w, .75), q(w, .9), round(sum(w) / n, 2),
            round(sum(1 for x in w if x > 25) / n, 4), round(sum(1 for x in w if x > 35) / n, 4),
            round(sum(1 for x in w if x > 45) / n, 4), q(cl, .5), q(cl, .9), round(sum(cl) / n, 2),
            round(sum(1 for x in dep if x == 0) / n, 4), round(sum(1 for x in dep if x == 1) / n, 4),
            round(sum(1 for x in dep if x == 2) / n, 4), round(sum(1 for x in dep if x >= 3) / n, 4),
            round(sum(st["fr"]) / n, 4), round(sum(1 for x in st["sw"] if x >= 7) / n, 4), round(sum(st["li"]) / n, 4),
            round(sum(1 for x in w if x <= 8) / n, 4), round(sum(w) / max(1, sum(cl)), 2),
        ])
    write_csv(os.path.join(args.outdir, "sentence_shape.csv"), shape_rows,
              ["type", "group", "sentences", "words_p10", "words_p25", "words_p50", "words_p75", "words_p90",
               "words_mean", "share_over_25", "share_over_35", "share_over_45", "clauses_p50", "clauses_p90",
               "clauses_mean", "depth0", "depth1", "depth2", "depth3plus", "fronted_adverbial_clause",
               "heavy_subject_7plus", "list_item_sentences", "share_8_or_fewer", "words_per_clause"])

    pos_rows = []
    pos_tags = ("NOUN", "PROPN", "CODE", "VERB", "AUX", "PRON", "ADJ", "ADV", "ADP", "DET", "CCONJ", "SCONJ", "PART", "NUM", "INTJ")
    for g, ty in units:
        if (g, ty) not in summary:
            continue
        tot = summary[(g, ty)]["tot"]
        n = sum(tot.get(f"POS:{p}", 0) for p in pos_tags + ("X", "SYM")) or 1
        shares = [round(tot.get(f"POS:{p}", 0) / n, 4) for p in pos_tags]
        nominal = sum(tot.get(f"POS:{p}", 0) for p in ("NOUN", "PROPN", "CODE", "ADJ", "ADP", "DET"))
        verbal = sum(tot.get(f"POS:{p}", 0) for p in ("VERB", "AUX", "PRON", "ADV", "SCONJ"))
        noun_verb = (tot.get("POS:NOUN", 0) + tot.get("POS:PROPN", 0) + tot.get("POS:CODE", 0)) / max(1, tot.get("POS:VERB", 0) + tot.get("POS:AUX", 0))
        pos_rows.append([ty, g, n] + shares + [round(noun_verb, 3), round(nominal / max(1, verbal), 3)])
    write_csv(os.path.join(args.outdir, "pos_profile.csv"), pos_rows,
              ["type", "group", "word_tokens"] + [f"share_{p.lower()}" for p in pos_tags] +
              ["nouns_per_verb", "nominal_to_verbal"])

    first_rows = []
    for g, ty in units:
        ts = pooled(g, ty)
        if not ts:
            continue
        c = collections.Counter(t["first_type"] for t in ts)
        n = sum(c.values())
        for ft, v in c.most_common():
            first_rows.append([ty, g, ft, v, n, round(v / n, 4)])
    write_csv(os.path.join(args.outdir, "first_sentence_types.csv"), first_rows,
              ["type", "group", "first_sentence_type", "texts", "of_texts", "share"])
    summ_rows = []
    for g in GROUPS:
        c = collections.Counter(t.get("first_type_summary") for t in texts.get((g, "issue_body"), [])
                                if t.get("first_type_summary"))
        n = sum(c.values())
        for ft, v in c.most_common():
            summ_rows.append([g, ft, v, n, round(v / n, 4)])
    write_csv(os.path.join(args.outdir, "first_sentence_types_issue_summary.csv"), summ_rows,
              ["group", "first_sentence_type", "texts", "of_texts", "share"])

    subj_rows = []
    for g in GROUPS:
        ss = subjects.get(g, [])
        if not ss:
            continue
        n = len(ss)
        mood = collections.Counter(s["mood"] for s in ss)
        non_form = [s for s in ss if s["mood"] not in ("formulaic", "empty")]
        nf = len(non_form) or 1
        row = [g, n, round(sum(1 for s in ss if s["prefix"]) / n, 4), round(sum(1 for s in ss if s["final_period"]) / n, 4),
               round(sum(1 for s in ss if s["first_upper"]) / n, 4), q([s["chars"] for s in ss], .5),
               q([s["chars"] for s in ss], .9), q([s["words"] for s in ss], .5), round(mood["formulaic"] / n, 4)]
        for m in ("imperative", "past", "third_person", "gerund", "noun_phrase", "other"):
            row.append(round(sum(1 for s in non_form if s["mood"] == m) / nf, 4))
        subj_rows.append(row)
    write_csv(os.path.join(args.outdir, "commit_subjects.csv"), subj_rows,
              ["group", "subjects", "component_prefix", "final_period", "capitalised", "chars_p50", "chars_p90",
               "words_p50", "formulaic", "imperative", "past", "third_person", "gerund", "noun_phrase", "other"])
    subj_examples = []
    for g in ("maintainer", "ours", "ai_other", "regular"):
        for m in ("past", "third_person", "gerund", "noun_phrase"):
            ex = [s for s in subjects.get(g, []) if s["mood"] == m][:5]
            for s in ex:
                subj_examples.append([g, m, s["subject"], s["url"]])
    write_csv(os.path.join(args.outdir, "commit_subject_examples.csv"), subj_examples, ["group", "mood", "subject", "url"])

    sep_rows = []
    main_keys = [k for k in keys if k.endswith(":*") or k.count(":") <= 2 or k.startswith(("W7:", "TA:", "MOOD:", "THEME:"))]
    for pool in POOLS:
        ours = [t for t in pooled("ours", pool) if t["n_words"] >= MIN_WORDS_AUC]
        mts = [t for t in pooled("maintainer", pool) if t["n_words"] >= MIN_WORDS_AUC]
        if not ours or not mts:
            continue
        for k in main_keys:
            xo = [1000 * t["_feat"].get(k, 0) / t["n_words"] for t in ours]
            xm = [1000 * t["_feat"].get(k, 0) / t["n_words"] for t in mts]
            if not any(xo) and not any(xm):
                continue
            ro = 1000 * sum(t["_feat"].get(k, 0) for t in ours) / sum(t["n_words"] for t in ours)
            rm = 1000 * sum(t["_feat"].get(k, 0) for t in mts) / sum(t["n_words"] for t in mts)
            a = auc(xo, xm)
            sep_rows.append([pool, k, len(ours), len(mts), round(rm, 3), round(ro, 3),
                             round((ro + 0.05) / (rm + 0.05), 2), a, round(abs(a - 0.5), 3) if a != "" else "",
                             round(sum(1 for x in xm if x) / len(xm), 3), round(sum(1 for x in xo if x) / len(xo), 3),
                             q(xm, .5), q(xm, .9), q(xo, .5), q(xo, .9)])
    sep_rows.sort(key=lambda r: (r[0], -(r[8] or 0)))
    write_csv(os.path.join(args.outdir, "separation_ours_vs_maintainers.csv"), sep_rows,
              ["pool", "feature", "our_texts", "maintainer_texts", "maintainer_per_1000w", "ours_per_1000w",
               "ratio", "auc", "separation", "maintainer_share_texts", "ours_share_texts", "maintainer_text_p50",
               "maintainer_text_p90", "ours_text_p50", "ours_text_p90"])

    ci_rows = []
    top = collections.defaultdict(list)
    for r in sep_rows:
        if r[8] != "" and r[8] >= 0.12:
            top[r[0]].append(r[1])
    for pool, ks in top.items():
        for k in ks[:40]:
            for g in ("maintainer", "regular", "ai_other", "ours"):
                ts = [t for t in pooled(g, pool) if t["n_words"] > 0]
                if not ts:
                    continue
                lo, hi = boot_ci(ts, k)
                rate = 1000 * sum(t["_feat"].get(k, 0) for t in ts) / sum(t["n_words"] for t in ts)
                ci_rows.append([pool, k, g, round(rate, 3), lo, hi])
    write_csv(os.path.join(args.outdir, "bootstrap_ci_top_features.csv"), ci_rows,
              ["pool", "feature", "group", "per_1000_words", "ci95_low", "ci95_high"])

    auth_rows = []
    for pool in ("all_prose", "conversation", "description", "commit_body"):
        by_author = collections.defaultdict(list)
        for t in pooled("maintainer", pool):
            if t["n_words"] > 0:
                by_author[t["author"]].append(t)
        tops = sorted(by_author, key=lambda a: -sum(t["n_words"] for t in by_author[a]))[:8]
        for k in top.get(pool, [])[:25]:
            ours = [t for t in pooled("ours", pool) if t["n_words"] > 0]
            ro = 1000 * sum(t["_feat"].get(k, 0) for t in ours) / max(1, sum(t["n_words"] for t in ours))
            row = [pool, k, round(ro, 3)]
            same_side = 0
            mall = [t for t in pooled("maintainer", pool) if t["n_words"] > 0]
            rm = 1000 * sum(t["_feat"].get(k, 0) for t in mall) / max(1, sum(t["n_words"] for t in mall))
            for a in tops:
                ts = by_author[a]
                ra = 1000 * sum(t["_feat"].get(k, 0) for t in ts) / sum(t["n_words"] for t in ts)
                row.append(round(ra, 3))
                if (ro > rm and ra < ro) or (ro < rm and ra > ro):
                    same_side += 1
            row.append(same_side)
            auth_rows.append(row + [";".join(tops)])
    write_csv(os.path.join(args.outdir, "maintainer_author_check.csv"), auth_rows,
              ["pool", "feature", "ours_per_1000w"] + [f"maintainer_{i + 1}" for i in range(8)] +
              ["maintainers_on_far_side_of_ours", "maintainer_order"])

    text_rows = []
    for g, ty in units:
        ts = [t for t in pooled(g, ty) if t["n_words"] > 0]
        if not ts:
            continue
        n = len(ts)
        tot = summary[(g, ty)]["tot"]
        has = summary[(g, ty)]["has"]
        contr = tot.get("T5:contraction:*", 0)
        full = tot.get("X:full_forms", 0)
        lp = [t["list_parallel"] for t in ts if t.get("list_parallel") is not None]
        tr = [t["title_repeat"] for t in ts if t.get("title_repeat") is not None]
        th = {k: tot.get(f"THEME:{k}", 0) for k in ("linked", "new", "pronoun", "none")}
        th_n = sum(th.values()) or 1
        mixed = sum(1 for t in ts if t["_feat"].get("TERM:qube", 0) and (t["_feat"].get("TERM:vm", 0) or t["_feat"].get("TERM:domain", 0)))
        qube_users = sum(1 for t in ts if t["_feat"].get("TERM:qube", 0) or t["_feat"].get("TERM:vm", 0) or t["_feat"].get("TERM:domain", 0))
        text_rows.append([
            ty, g, n, round(has.get("T5:opener:*", 0) / n, 4), round(has.get("T5:closer:*", 0) / n, 4),
            round(has.get("T6:self_reference", 0) / n, 4), round(sum(tr) / len(tr), 4) if tr else "", len(tr),
            round(sum(lp) / len(lp), 4) if lp else "", len(lp), round(contr / (contr + full), 4) if contr + full else "",
            round(th["linked"] / th_n, 4), round(th["new"] / th_n, 4), round(th["pronoun"] / th_n, 4),
            round(th["none"] / th_n, 4), round(mixed / qube_users, 4) if qube_users else "", qube_users,
            round(sum(t.get("flags", {}).get("headings", 0) > 0 for t in ts) / n, 4),
            round(sum(t.get("flags", {}).get("list_items", 0) > 0 for t in ts) / n, 4),
            round(sum(t.get("flags", {}).get("bold_label_items", 0) > 0 for t in ts) / n, 4),
        ])
    write_csv(os.path.join(args.outdir, "text_level.csv"), text_rows,
              ["type", "group", "texts", "phatic_opener", "phatic_closer", "self_reference", "first_sentence_repeats_title",
               "titled_texts", "lists_parallel", "texts_with_3plus_items", "contraction_ratio", "theme_linked",
               "theme_new", "theme_pronoun", "theme_no_subject", "mixes_qube_with_vm_or_domain", "texts_naming_qubes",
               "has_heading", "has_list", "has_bold_label_item"])

    lem_rows = []
    by_pool = collections.defaultdict(collections.Counter)
    for key, c in lemmas.items():
        g, ty = key.split("|", 1)
        for pool, tys in POOLS.items():
            if ty in tys:
                by_pool[(g, pool)].update(c)
    sets = {"booster": lx.BOOSTERS, "evidence_verb": lx.EVIDENCE_VERBS}
    for (g, pool), c in sorted(by_pool.items()):
        total = sum(c.values()) or 1
        for name, words in sets.items():
            n = sum(v for lp, v in c.items() if lp.rsplit("|", 1)[0] in words)
            lem_rows.append([pool, g, name, n, round(1000 * n / total, 3)])
    write_csv(os.path.join(args.outdir, "lexical_sets.csv"), lem_rows, ["pool", "group", "set", "count", "per_1000_tokens"])

    key_rows = []
    for pool in POOLS:
        co, cm = by_pool.get(("ours", pool)), by_pool.get(("maintainer", pool))
        if not co or not cm:
            continue
        no, nm = sum(co.values()), sum(cm.values())
        for lp in set(co) | set(cm):
            a, b = co.get(lp, 0), cm.get(lp, 0)
            if a + b < 8:
                continue
            e1 = no * (a + b) / (no + nm)
            e2 = nm * (a + b) / (no + nm)
            g2 = 2 * ((a * math.log(a / e1) if a else 0) + (b * math.log(b / e2) if b else 0))
            lr = math.log2(((a + 0.5) / no) / ((b + 0.5) / nm))
            lem, pos = lp.rsplit("|", 1)
            key_rows.append([pool, lem, pos, a, b, round(1e6 * a / no, 1), round(1e6 * b / nm, 1), round(lr, 3),
                             round(g2, 2), "ours" if lr > 0 else "maintainers"])
    key_rows.sort(key=lambda r: (r[0], -r[8]))
    write_csv(os.path.join(args.outdir, "keyness_ours_vs_maintainers.csv"), key_rows,
              ["pool", "lemma", "pos", "ours_count", "maintainer_count", "ours_per_million", "maintainer_per_million",
               "log2_ratio", "log_likelihood_g2", "overused_by"])

    meta = {"verbs_in_lexicon": len(verbs), "groups": {f"{g}|{ty}": {k: v for k, v in s.items() if k in ("texts", "words", "sents", "finite")}
                                                       for (g, ty), s in summary.items()},
            "subjects": {g: len(v) for g, v in subjects.items()}}
    with open(os.path.join(args.outdir, "corpus_size.json"), "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=1, sort_keys=True)
    print(json.dumps(meta["subjects"]), meta["verbs_in_lexicon"])


if __name__ == "__main__":
    main()
