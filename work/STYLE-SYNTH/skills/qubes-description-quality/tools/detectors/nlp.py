import functools

import spacy
from spacy.language import Language

MODEL = "en_core_web_sm"


@Language.component("paragraph_breaks")
def paragraph_breaks(doc):
    for tok in doc[1:]:
        prev = doc[tok.i - 1]
        if prev.is_space and "\n" in prev.text:
            tok.is_sent_start = True
    return doc


@functools.lru_cache(maxsize=2)
def load(model=MODEL):
    nlp = spacy.load(model, exclude=["ner"])
    nlp.add_pipe("paragraph_breaks", before="parser")
    return nlp
