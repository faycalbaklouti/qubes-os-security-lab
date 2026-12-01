"""Running one reviewer: which program and model a lane uses, and how its answer is read."""

import json
import subprocess
from dataclasses import dataclass
from pathlib import Path
from typing import ClassVar, Final, assert_never, final

from pydantic import BaseModel, ConfigDict, JsonValue, ValidationError

from qsr.schema import Lane

QSR_EXEC: Final = "/srv/qubes-lab/harness/bin/qsr-exec"
TIMEOUT: Final = "/usr/bin/timeout"
CLAUDE_MODEL: Final = "claude-fable-5-2"
GEMINI_MODEL: Final = "gemini-4-carbon"
LANE_USER: Final = {Lane.CLAUDE: "qsr-claude", Lane.GEMINI: "qsr-gemini"}
TOOLS: Final = "Read,Grep,Glob,Bash,Write,Edit"
INSTRUCTION: Final = "Your instructions are on standard input. Follow them exactly."
STDERR_KEPT: Final = 4000


class ClaudeReply(BaseModel):
    """What `claude -p --output-format json --json-schema ...` prints."""

    model_config: ClassVar[ConfigDict] = ConfigDict(frozen=True, extra="ignore")
    result: str = ""
    structured_output: JsonValue = None


class GeminiReply(BaseModel):
    """What `gemini -p --output-format json` prints."""

    model_config: ClassVar[ConfigDict] = ConfigDict(frozen=True, extra="ignore")
    response: str = ""


@dataclass(frozen=True, slots=True)
class LaneRun:
    """One reviewer call. The name of workdir also names the call's record files."""

    lane: Lane
    prompt: str
    workdir: Path
    minutes: int


@dataclass(frozen=True, slots=True)
class LaneAnswer[T: BaseModel]:
    """A parsed answer, with the program's raw output kept for the record."""

    value: T
    raw: str


@final
class LaneError(Exception):
    """A reviewer run failed, or its answer did not match the schema."""

    def __init__(self, lane: Lane, reason: str, raw: str) -> None:
        """Record which lane failed, why, and what the program printed."""
        super().__init__(f"{lane}: {reason}")
        self.reason: str = reason
        self.raw: str = raw


def _command(run: LaneRun, schema: type[BaseModel]) -> list[str]:
    match run.lane:
        case Lane.CLAUDE:
            return [
                "claude",
                "-p",
                INSTRUCTION,
                "--model",
                CLAUDE_MODEL,
                "--effort",
                "max",
                "--output-format",
                "json",
                "--json-schema",
                json.dumps(schema.model_json_schema()),
                "--no-session-persistence",
                "--tools",
                TOOLS,
                "--allowedTools",
                TOOLS,
                "--permission-mode",
                "dontAsk",
            ]
        case Lane.GEMINI:
            return [
                "gemini",
                "-p",
                INSTRUCTION,
                "-m",
                GEMINI_MODEL,
                "--output-format",
                "json",
                "--skip-trust",
                "--approval-mode",
                "yolo",
            ]
        case _:
            assert_never(run.lane)


def _json_candidates(text: str) -> list[str]:
    fenced = [block.removeprefix("json").strip() for block in text.split("```")[1::2]]
    first, last = text.find("{"), text.rfind("}")
    span = [text[first : last + 1]] if 0 <= first < last else []
    return [*reversed(fenced), *span]


def _from_text[T: BaseModel](text: str, schema: type[T]) -> T | None:
    for candidate in _json_candidates(text):
        try:
            return schema.model_validate_json(candidate)
        except ValidationError:
            continue
    return None


def _value[T: BaseModel](lane: Lane, stdout: str, schema: type[T]) -> T | None:
    match lane:
        case Lane.CLAUDE:
            reply = ClaudeReply.model_validate_json(stdout)
            if reply.structured_output is None:
                return _from_text(reply.result, schema)
            return schema.model_validate(reply.structured_output)
        case Lane.GEMINI:
            return _from_text(GeminiReply.model_validate_json(stdout).response, schema)
        case _:
            assert_never(lane)


def ask[T: BaseModel](run: LaneRun, schema: type[T]) -> LaneAnswer[T]:
    """Run the lane's reviewer program in the sandbox and parse its final answer into schema.

    Raises:
        LaneError: the program failed, or its answer does not match schema.
    """
    done = subprocess.run(
        [QSR_EXEC, LANE_USER[run.lane], str(run.workdir), TIMEOUT, f"{run.minutes}m", *_command(run, schema)],
        input=run.prompt,
        capture_output=True,
        text=True,
        check=False,
    )
    raw = f"exit {done.returncode}\n--- stdout ---\n{done.stdout}\n--- stderr ---\n{done.stderr[-STDERR_KEPT:]}"
    try:
        value = _value(run.lane, done.stdout, schema)
    except ValidationError as error:
        raise LaneError(run.lane, f"exit {done.returncode}, output is not the expected JSON", raw) from error
    if value is None:
        raise LaneError(run.lane, f"exit {done.returncode}, no {schema.__name__} in the answer", raw)
    return LaneAnswer(value, raw)
