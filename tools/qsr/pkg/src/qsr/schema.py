"""What the reviewers return: one set of models for the prompts, the JSON Schema and the parsing."""

from enum import StrEnum
from typing import ClassVar, Final

from pydantic import BaseModel, ConfigDict, Field

FROZEN: Final = ConfigDict(frozen=True, extra="forbid")


class Severity(StrEnum):
    """Severity after review."""

    HIGH = "HIGH"
    MEDIUM = "MEDIUM"
    LOW = "LOW"


class Verdict(StrEnum):
    """A refuter's decision on one finding."""

    CONFIRMED = "CONFIRMED"
    PARTLY = "PARTLY"
    REFUTED = "REFUTED"


class Lane(StrEnum):
    """A model family. Each lane runs its own reviewer program as its own user."""

    CLAUDE = "claude"
    GEMINI = "gemini"


class Finding(BaseModel):
    """One reported defect, tied to exact lines of the checkout."""

    model_config: ClassVar[ConfigDict] = FROZEN
    title: str
    file: str = Field(description="Path relative to the checkout root.")
    line: int
    severity: Severity
    attacker: str = Field(description="Who controls the input, for example 'any app qube' or 'sys-usb'.")
    boundary: str = Field(description="The boundary crossed, for example 'app qube to dom0'.")
    source: str = Field(description="Where the attacker data enters, with file:line.")
    sink: str = Field(description="Where the data is misused, with file:line.")
    decisive_lines: tuple[str, ...] = Field(description="file:line references, each with the quoted code.")
    exploit_scenario: str
    verification: str = Field(description="What you ran and what it printed, or 'not run'.")
    recommendation: str
    confidence: float = Field(description="0.7 to 1.0, as defined in the rules.")


class FinderReport(BaseModel):
    """A finder's whole answer."""

    model_config: ClassVar[ConfigDict] = FROZEN
    findings: tuple[Finding, ...]
    outside_threat_model: tuple[Finding, ...]
    files_reviewed: tuple[str, ...]
    summary: str


class RefuterReport(BaseModel):
    """A refuter's answer on one finding."""

    model_config: ClassVar[ConfigDict] = FROZEN
    verdict: Verdict
    in_threat_model: bool
    severity: Severity | None = Field(description="Severity after your check; null if the defect is not real.")
    evidence: tuple[str, ...] = Field(description="file:line references, each with the quoted code.")
    test: str = Field(description="The local test you ran and what it printed, or 'not run'.")
    reasoning: str
