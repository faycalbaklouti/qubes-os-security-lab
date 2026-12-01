"""The prompts. Both lanes get the same rules file and the same JSON Schema for their answer."""

import json
from pathlib import Path
from typing import Final

from pydantic import BaseModel

from qsr.schema import FinderReport, Finding, RefuterReport
from qsr.source import SCRATCH, Target

RULES: Final = Path("/srv/qubes-lab/harness/etc/qubes-review.md")


def _answer_format(schema: type[BaseModel]) -> str:
    return (
        "Your final reply must be one JSON object that matches this JSON Schema, and nothing else:\n"
        f"```json\n{json.dumps(schema.model_json_schema(), indent=1)}\n```\n"
    )


def finder(target: Target, files: tuple[str, ...]) -> str:
    """Ask for an independent review of the target."""
    scope = "\n".join(f"- {name}" for name in files)
    if target.base is None:
        task = f"Review these files of the checkout at {target.rev[:12]} ({target.label}):"
    else:
        task = (
            f"Review the change from {target.base[:12]} to {target.rev[:12]}. The diff is in "
            f"`{SCRATCH}/change.diff`. Report defects that the change adds, and defects in the changed code "
            "that the change fails to fix. Changed files:"
        )
    return (
        f"{RULES.read_text()}\n\n## Your task\n\n{task}\n{scope}\n\n"
        "Read the files, follow the data from each attacker-controlled source to its sinks, and read callers "
        "and callees in the rest of the checkout as needed.\n\n"
        f"Static analyzer output for these files is in `{SCRATCH}/analyzers.txt`. Treat it as hints: most of "
        "it is noise, and a hint is not a finding until you have traced it.\n\n"
        f"{_answer_format(FinderReport)}"
    )


def refuter(finding: Finding) -> str:
    """Ask the other lane to disprove one finding."""
    claim = json.dumps(finding.model_dump(mode="json"), indent=1)
    return (
        f"{RULES.read_text()}\n\n## Your task\n\n"
        "Another reviewer reported the finding below for this checkout. Try to prove it wrong. Check every "
        "step against the code: does the attacker really control the source in a default installation, does "
        "a check elsewhere stop the input, does a caller never pass such input, does the default policy deny "
        "the call, and does the sink really do what the finding says? If you can, confirm or refute it with a "
        "small local test in your scratch folder. Decide CONFIRMED, PARTLY (real, but smaller or different "
        "than reported) or REFUTED, and whether it is inside the Qubes threat model.\n\n"
        f"```json\n{claim}\n```\n\n"
        f"{_answer_format(RefuterReport)}"
    )
