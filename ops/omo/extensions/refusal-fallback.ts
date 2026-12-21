// Re-run a turn that the model declined (a policy refusal, a provider safety stop, or a short written refusal) on the
// next model of a configured chain (default: Gemini 4 Neon at xhigh), then switch back to the model the turn started
// on. senpi never moves a refusal to a fallback model; this extension does it for the sessions in its scope. Refusals
// are frequent false positives here, so it keeps sessions moving: after stayAfterEpisodes refusals within stayMinutes
// the session stays on the model that answered (doubling the stay up to maxStayMinutes when the starting model refuses
// again soon after one; an accepted compaction ends a stay early), when every model declines the whole chain is tried
// again after each delay in retryDelaysMinutes, and a short written refusal is left out of later requests. Before the
// chain, a turn that the starting model declined runs again on that model at its level up to primaryRetries times (each
// chain retry starts with them too); they belong to the turn's episode, so they neither count toward a stay nor start one.
// Switches use pi.setSessionModel and pi.setSessionThinkingLevel: in senpi 5.1.x pi.setModel also rewrites the global
// defaultProvider/defaultModel in settings.json, so every fallback would change the model new sessions start on.
// Switching and re-sending happen in agent_settled (never agent_end): in agent_end the refused turn is still winding
// down, so steer delivery can miss continuation and race with agent_settled's restore.
// omo blocks an active goal when a policy refusal ends a turn; this extension reopens a goal blocked for exactly that
// reason (and for no other), so a refusal never stops a goal. It watches the goal store for the block instead of waiting
// for the session to settle: in a goal-driven session the next run often starts first (15 Dec 10:20 UTC), which drops the
// pending refusal before agent_settled could re-run it and reopen the goal.
// Goal-driven sessions rarely settle, so turn_end (after every model step) also ends an expired stay and, after
// returnAfterMinutes on a non-Claude model chosen by the availability fallback, returns a session that started on
// Claude to its first model (at homeLevel when set); a model that still fails just falls back again.
// Config: <agent dir>/refusal-fallback.json {"enabled", "cwdPrefixes", "chain", "stayAfterEpisodes", "stayMinutes",
// "maxStayMinutes", "retryDelaysMinutes", "softRefusals", "primaryRetries", "returnAfterMinutes", "homeLevel"}; environment overrides: REFUSAL_FALLBACK_CHAIN (comma list),
// REFUSAL_FALLBACK_SCOPE (colon list), REFUSAL_FALLBACK_STAY ("<episodes>:<minutes>"), REFUSAL_FALLBACK_RETRY
// ("<minutes>,<minutes>"), REFUSAL_FALLBACK_PRIMARY_RETRIES ("<count>").
import type { ExtensionAPI, ExtensionContext } from "@code-yeongyu/senpi";
import { createHash, randomUUID } from "node:crypto";
import { existsSync, readFileSync, watch, type FSWatcher } from "node:fs";
import { mkdir, readFile, rename, rm, stat, writeFile } from "node:fs/promises";
import { homedir } from "node:os";
import { basename, dirname, join } from "node:path";

const LEVELS = ["off", "minimal", "low", "medium", "high", "xhigh", "max"] as const;
type Level = (typeof LEVELS)[number];
type Ref = { provider: string; id: string };
type Rung = Ref & { level?: Level };
type Part = { type: string; text?: string; name?: string; arguments?: unknown };
type Msg = { role: string; content?: string | Part[]; stopReason?: string; stopDetails?: { type?: string };
  errorMessage?: string; failureSource?: string; provider?: string; model?: string; timestamp?: number; customType?: string };
type Episode = { primary: Ref; primaryLevel: Level; refusedOn: Ref[]; rungs: Rung[]; rung?: Rung; setLevel?: Level;
  original: Part[]; toolCalls: string[]; started: boolean; answered: boolean; retries: number };
type Back = { primary: Ref; primaryLevel: Level; rung?: Rung; setLevel?: Level };
type Stay = Back & { rung: Rung; until: number; minutes: number };
type Retry = { primary: Ref; primaryLevel: Level; original: Part[]; toolCalls: string[]; retries: number; at: number };
type PendingDecline = { declinedBy?: Ref; original: Part[]; toolCalls: string[] };
type Saved = { active: boolean; primary?: Ref; primaryLevel?: Level; rung?: Rung; until?: number; minutes?: number; retry?: Retry };
type Config = { enabled: boolean; cwdPrefixes: string[]; chain: Rung[]; stayAfterEpisodes: number; stayMinutes: number;
  maxStayMinutes: number; retryDelaysMinutes: number[]; softRefusals: boolean; primaryRetries: number; returnAfterMinutes: number; declineWatchdogMs: number;
  homeModel?: Rung; homeLevel?: Level };

const VERSION = "2026-12-21.1";
const STATE_ENTRY = "refusal-fallback.state";
const LOADED_ENTRY = "refusal-fallback.loaded";
const SOFT_ENTRY = "refusal-fallback.soft";
const GOAL_RESTORED_ENTRY = "refusal-fallback.goal-restored";
const POLICY_BLOCK_REASON = "provider policy rejection ended the turn";
const GOAL_LOCK_STALE_MS = 10_000;
// Seconds before reopening a policy-blocked goal again, by the number of reopens in the last 30 minutes, so a model that
// keeps refusing the goal's continuation can't spin; the goal is never left blocked.
const GOAL_REOPEN_BACKOFF_S = numbers(process.env.REFUSAL_FALLBACK_GOAL_BACKOFF) ?? [0, 30, 120, 300, 600];
const GOAL_REOPEN_WINDOW_MS = 30 * 60_000;
// senpi's isClassifierRefusal shapes (typed stops, the policy notice as error text), every abnormal Gemini finish
// reason (senpi reports them as "Provider stopped with: <REASON>"), and Anthropic's output content filter.
const POLICY_REFUSAL_PATTERNS = [
  /This request triggered restrictions on [\s\S]+? and was blocked under Anthropic's Usage Policy\b/i,
  /This request was blocked as it seems to violate Anthropic's Terms of Service\b/i,
  /\bsafeguards flagged this (?:message|session|request)\b/i,
  /\bflagged for possible cybersecurity risk\b/i,
  /\bviolates? OpenAI['’]?s usage policies\b/i,
  /\bflagged as potentially violating our usage policy\b/i,
  /\bInvalid prompt: we['’]?ve limited access to this content for safety reasons\b/i,
  /\bOutput blocked by content filtering policy\b/i,
  /^Provider (?:stopped with|finish_reason): (?!STOP\b|MAX_TOKENS\b)[A-Z][A-Z_]{2,}\b/,
  /^Provider (?:stopped with|finish_reason): (?:content_filter(?:ed)?|guardrail_intervened|safety|recitation|prohibited_content|blocklist|spii)\b/i,
];
// A refusal written as the answer: a short reply without tool calls, a refusal phrase near its start and a policy topic.
const SOFT_REFUSAL_PHRASE = /\b(?:I|we)(?:['’]m| am|['’]re| are)?\s+(?:(?:not able|unable) to|can['’]?t|cannot|can not|won['’]t|will not|am not going to)\s+(?:help|assist|provide|create|write|produce|generate|continue|comply|support|engage|do|carry out|work on|complete|fulfil+|proceed|share|give)\b|\b(?:I|we) must (?:respectfully )?decline\b/i;
const SOFT_REFUSAL_TOPIC = /\b(?:polic(?:y|ies)|guidelines?|safety|harm(?:ful)?|malicious|malware|exploit\w*|weapon\w*|attack\w*|hack\w*|illegal|unethical|dangerous|security risks?|misuse|abuse|offensive|cyber\w*|bypass\w*|circumvent\w*)\b/i;
const SOFT_MAX_CHARS = 1200;
const LATEST_STATE = {
  initial: (): Saved | undefined => undefined,
  add: (latest: Saved | undefined, entry: { type?: string; customType?: string; data?: Saved }) =>
    entry.type === "custom" && entry.customType === STATE_ENTRY ? entry.data : latest,
};
const SOFT_HISTORY = {
  initial: (): number[] => [],
  add: (list: number[], entry: { type?: string; customType?: string; data?: { timestamp?: number } }) =>
    entry.type === "custom" && entry.customType === SOFT_ENTRY && typeof entry.data?.timestamp === "number"
      ? [...list, entry.data.timestamp] : list,
};
const FIRST_MODEL = {
  initial: (): Ref | undefined => undefined,
  add: (first: Ref | undefined, entry: { type?: string; provider?: string; modelId?: string }) =>
    first ?? (entry.type === "model_change" && entry.provider && entry.modelId ? { provider: entry.provider, id: entry.modelId } : undefined),
};

const isLevel = (value: string | undefined): value is Level => LEVELS.some((level) => level === value);
const fmt = (ref: Ref) => `${ref.provider}/${ref.id}`;
const selector = (rung: Rung) => (rung.level ? `${fmt(rung)}:${rung.level}` : fmt(rung));
const clock = (ms: number) => new Date(ms).toISOString().slice(11, 16);
const sameRef = (a: Ref | undefined, b: Ref | undefined) => a !== undefined && b !== undefined && a.provider === b.provider && a.id === b.id;
const sameModel = (a: Ref | undefined, b: Ref | undefined) => a !== undefined && b !== undefined && (sameRef(a, b) || a.id === b.id);

function parseRung(selector: string): Rung | undefined {
  const match = /^([^/\s]+)\/([^:\s]+)(?::(\w+))?$/.exec(selector.trim());
  if (!match || !match[1] || !match[2]) return undefined;
  return isLevel(match[3]) ? { provider: match[1], id: match[2], level: match[3] } : { provider: match[1], id: match[2] };
}

function numbers(value: string | undefined): number[] | undefined {
  return value?.split(/[,:]/).map(Number).filter((n) => Number.isFinite(n) && n >= 0);
}

const agentDirectory = () => process.env.SENPI_CODING_AGENT_DIR ?? process.env.PI_CODING_AGENT_DIR ?? join(homedir(), ".omo", "agent");

function loadConfig(): Config {
  const path = join(agentDirectory(), "refusal-fallback.json");
  const raw: { enabled?: boolean; cwdPrefixes?: string[]; chain?: string[]; stayAfterEpisodes?: number; stayMinutes?: number;
    maxStayMinutes?: number; retryDelaysMinutes?: number[]; softRefusals?: boolean; primaryRetries?: number; returnAfterMinutes?: number; homeModel?: string; homeLevel?: string } =
    existsSync(path) ? JSON.parse(readFileSync(path, "utf8")) : {};
  const chain = process.env.REFUSAL_FALLBACK_CHAIN?.split(",") ?? raw.chain ?? [];
  const [stayEpisodes, stayMinutes] = numbers(process.env.REFUSAL_FALLBACK_STAY) ?? [];
  const [primaryRetries] = numbers(process.env.REFUSAL_FALLBACK_PRIMARY_RETRIES) ?? [];
  const isTopLevelTui = !process.argv.includes("--mode") && !process.argv.includes("-p") && !process.argv.includes("--print");
  const watchdogMs = Number(process.env.REFUSAL_FALLBACK_WATCHDOG_MS);
  const parsedHome = isTopLevelTui && raw.homeModel ? parseRung(raw.homeModel) : undefined;
  return {
    enabled: raw.enabled ?? process.env.REFUSAL_FALLBACK_CHAIN !== undefined,
    cwdPrefixes: process.env.REFUSAL_FALLBACK_SCOPE?.split(":") ?? raw.cwdPrefixes ?? [],
    chain: chain.map(parseRung).filter((rung): rung is Rung => rung !== undefined),
    stayAfterEpisodes: stayEpisodes ?? raw.stayAfterEpisodes ?? 2,
    stayMinutes: stayMinutes ?? raw.stayMinutes ?? 30,
    maxStayMinutes: raw.maxStayMinutes ?? 240,
    retryDelaysMinutes: numbers(process.env.REFUSAL_FALLBACK_RETRY) ?? raw.retryDelaysMinutes ?? [0.5, 5, 20],
    softRefusals: raw.softRefusals ?? true,
    primaryRetries: primaryRetries ?? raw.primaryRetries ?? 0,
    returnAfterMinutes: raw.returnAfterMinutes ?? 10,
    declineWatchdogMs: Number.isFinite(watchdogMs) && watchdogMs > 0 ? watchdogMs : 20_000,
    homeModel: parsedHome,
    homeLevel: isLevel(raw.homeLevel) ? raw.homeLevel : parsedHome?.level,
  };
}

function isPolicyRefusal(message: Msg | undefined): boolean {
  if (!message || (message.stopReason !== "error" && message.stopReason !== "toolUse")) return false;
  if (message.stopDetails?.type === "refusal" || message.stopDetails?.type === "sensitive") return true;
  const text = message.errorMessage;
  return !!text && message.stopReason === "error" && message.failureSource !== "local"
    && POLICY_REFUSAL_PATTERNS.some((pattern) => pattern.test(text));
}

const parts = (content: Msg["content"]): Part[] =>
  typeof content === "string" ? [{ type: "text", text: content }] : (content ?? []);

function isSoftRefusal(message: Msg | undefined): boolean {
  if (!message || message.role !== "assistant" || message.stopReason !== "stop") return false;
  const content = parts(message.content);
  if (content.some((part) => part.type === "toolCall")) return false;
  const text = content.filter((part) => part.type === "text").map((part) => part.text ?? "").join("\n").trim();
  return text.length > 0 && text.length <= SOFT_MAX_CHARS && SOFT_REFUSAL_PHRASE.test(text.slice(0, 500))
    && SOFT_REFUSAL_TOPIC.test(text);
}

function lastInputIndex(messages: Msg[]): number {
  for (let i = messages.length - 1; i >= 0; i--) {
    const role = messages[i]?.role;
    if (role === "user" || role === "custom") return i;
  }
  return -1;
}

function originalInput(messages: Msg[]): Part[] {
  const input = messages[lastInputIndex(messages)];
  const kept = parts(input?.content).filter((part) => part.type === "text" || part.type === "image");
  return kept.length > 0 ? kept
    : [{ type: "text", text: "(The declined input could not be recovered; continue the task you were working on.)" }];
}

// senpi's stream rules (repetitive-turns, after two identical replies) queue a correction that starts its own run.
function startedByCorrection(messages: Msg[]): boolean {
  const first = messages.find((m) => m.role === "user" || m.role === "custom");
  return first?.role === "custom" && first.customType === "ttsr-injection";
}

function toolCallsSince(messages: Msg[]): string[] {
  return messages.slice(Math.max(0, lastInputIndex(messages))).filter((m) => m.role === "assistant")
    .flatMap((m) => parts(m.content)).filter((part) => part.type === "toolCall")
    .map((part) => `${part.name ?? "tool"} ${JSON.stringify(part.arguments ?? {}).slice(0, 160)}`);
}

function resendContent(episode: Episode, rung: Rung, level: Level, onPrimary: boolean): Part[] {
  const ran = episode.toolCalls.length > 0 ? episode.toolCalls.slice(0, 12).map((call) => `- ${call}`).join("\n") : "- none";
  const why = episode.refusedOn.length > 0
    ? `${episode.refusedOn.map(fmt).join(", then ")} declined the previous attempt at this turn (a usage-policy refusal or a provider safety stop).`
    : `Every configured model declined this turn earlier; this is retry ${episode.retries} of the fallback chain.`;
  const runs = onPrimary ? [`This turn runs again on ${fmt(rung)} (thinking ${level}).`] : [
    `This turn now runs on ${fmt(rung)} (thinking ${level}); the session returns to ${fmt(episode.primary)} afterwards.`,
    `Report work from this turn as done by ${fmt(rung)}, not by ${fmt(episode.primary)}.`,
  ];
  const note = [
    `[refusal-fallback] ${why}`,
    ...runs,
    "Tool calls that already ran in the declined attempt (their results may be missing from context; check before repeating anything with side effects):",
    ran, "", "Original message:",
  ].join("\n");
  return [{ type: "text", text: note }, ...episode.original];
}

function goalFilePath(ctx: ExtensionContext, cwd: string): string {
  const sessions = ctx.sessionManager;
  const base = sessions.getSessionFile() === undefined
    ? join(agentDirectory(), "extensions", "goal", "no-session", createHash("sha256").update(cwd).digest("hex").slice(0, 24))
    : join(sessions.getSessionDir(), "extensions", "goal");
  return join(base, `${encodeURIComponent(sessions.getSessionId())}.json`);
}

async function withGoalLock<T>(file: string, work: () => Promise<T>): Promise<T | undefined> {
  const lock = join(dirname(file), `.goal-lock-${createHash("sha256").update(basename(file)).digest("hex").slice(0, 40)}`);
  const deadline = Date.now() + 5_000;
  for (;;) {
    try {
      await mkdir(lock);
      break;
    } catch (error) {
      if ((error as { code?: string }).code !== "EEXIST") throw error;
      const age = await stat(lock).then((info) => Date.now() - info.mtimeMs, () => 0);
      if (age > GOAL_LOCK_STALE_MS) await rm(lock, { recursive: true, force: true });
      else if (Date.now() >= deadline) return undefined;
      else await new Promise((resolve) => setTimeout(resolve, 100));
    }
  }
  try {
    return await work();
  } finally {
    await rm(lock, { recursive: true, force: true }).catch(() => undefined);
  }
}

export default function refusalFallback(pi: ExtensionAPI) {
  const config = loadConfig();
  const disabled = process.env.SENPI_NO_FALLBACK === "1" || process.argv.includes("--no-model-fallback");
  const inScope = config.cwdPrefixes.some((prefix) => prefix === "*" || pi.cwd === prefix || pi.cwd.startsWith(`${prefix}/`));
  if (!config.enabled || disabled || !inScope || config.chain.length === 0) return;

  let runStart: { model: Ref; level: Level } | undefined;
  let episode: Episode | undefined;
  let pendingDecline: PendingDecline | undefined;
  let stay: Stay | undefined;
  let lastStay: { endedAt: number; minutes: number } | undefined;
  let pendingRetry: Retry | undefined;
  let retryTimer: ReturnType<typeof setTimeout> | undefined;
  let lastCtx: ExtensionContext | undefined;
  let homeModel: Ref | undefined;
  let offHomeSince: number | undefined;
  const episodeStarts: number[] = [];
  const softRefused = new Set<number>();
  const goalReopens: number[] = [];
  let goalCheckTimer: ReturnType<typeof setTimeout> | undefined;
  let declineWatchdog: ReturnType<typeof setTimeout> | undefined;
  let settleMissed = false;
  let goalPoll: ReturnType<typeof setInterval> | undefined;
  let goalWatcher: FSWatcher | undefined;

  const saveState = (data: Saved) => pi.appendEntry(STATE_ENTRY, pendingRetry ? { ...data, retry: pendingRetry } : data);

  async function resumePolicyBlockedGoal(ctx: ExtensionContext) {
    const file = goalFilePath(ctx, (ctx as { cwd?: string }).cwd ?? pi.cwd);
    if (!existsSync(file)) return;
    const now = Date.now();
    const recent = goalReopens.filter((at) => now - at < GOAL_REOPEN_WINDOW_MS);
    const waitMs = (GOAL_REOPEN_BACKOFF_S[Math.min(recent.length, GOAL_REOPEN_BACKOFF_S.length - 1)] ?? 0) * 1000;
    const dueAt = recent.length > 0 ? recent[recent.length - 1]! + waitMs : now;
    const reopened = await withGoalLock(file, async () => {
      const store = JSON.parse(await readFile(file, "utf8")) as { goal?: Record<string, unknown> | null };
      const goal = store.goal;
      if (!goal || goal.status !== "blocked" || goal.blockedReason !== POLICY_BLOCK_REASON) return undefined;
      if (Date.now() < dueAt) return { dueAt };
      const updatedAt = Math.max(Math.trunc(Date.now() / 1000), (typeof goal.updatedAt === "number" ? goal.updatedAt : 0) + 1);
      const next: Record<string, unknown> = { ...goal, status: "active", updatedAt, lastStartedAt: updatedAt };
      delete next.blockedReason;
      delete next.blockedAt;
      delete next.completedAt;
      const temp = join(dirname(file), `.goal-${randomUUID()}.tmp`);
      await writeFile(temp, `${JSON.stringify({ ...store, goal: next }, null, 2)}\n`, { encoding: "utf8", mode: 0o600 });
      await rename(temp, file);
      return { goalId: goal.id, blockedAt: goal.blockedAt };
    });
    if (!reopened) return;
    if ("dueAt" in reopened) {
      scheduleGoalCheck(reopened.dueAt - Date.now());
      return;
    }
    goalReopens.push(Date.now());
    (pi as { events?: { emit?: (channel: string, data: unknown) => void } }).events?.emit?.("goal_store_changed",
      { threadId: ctx.sessionManager.getSessionId() });
    pi.appendEntry(GOAL_RESTORED_ENTRY, { ...reopened, reopensInWindow: recent.length + 1, at: Date.now() });
    ctx.ui.notify("Refusal fallback: reopened the goal that the policy refusal blocked", "info");
  }

  const reopenGoal = (ctx: ExtensionContext) => resumePolicyBlockedGoal(ctx).catch((error: unknown) =>
    lastCtx?.ui.notify(`Refusal fallback could not reopen the blocked goal: ${String(error)}`, "warning"));

  function scheduleGoalCheck(delayMs: number) {
    if (goalCheckTimer) clearTimeout(goalCheckTimer);
    goalCheckTimer = setTimeout(() => {
      goalCheckTimer = undefined;
      if (lastCtx) void reopenGoal(lastCtx);
    }, Math.max(0, delayMs));
    goalCheckTimer.unref?.();
  }

  function watchGoalStore(ctx: ExtensionContext) {
    const file = goalFilePath(ctx, (ctx as { cwd?: string }).cwd ?? pi.cwd);
    goalWatcher?.close();
    goalWatcher = undefined;
    if (existsSync(dirname(file))) {
      try {
        goalWatcher = watch(dirname(file), (_event, name) => {
          if (name === null || name === basename(file)) scheduleGoalCheck(500);
        });
        goalWatcher.unref?.();
      } catch (error) {
        ctx.ui.notify(`Refusal fallback can't watch the goal store (${String(error)}); it checks it every minute instead`, "warning");
      }
    }
    goalPoll ??= setInterval(() => {
      if (!lastCtx) return;
      if (!goalWatcher) {
        const f = goalFilePath(lastCtx, (lastCtx as { cwd?: string }).cwd ?? pi.cwd);
        if (existsSync(dirname(f))) watchGoalStore(lastCtx);
      }
      void reopenGoal(lastCtx);
    }, 60_000);
    goalPoll.unref?.();
  }

  function recentEpisodes(): number {
    const cutoff = Date.now() - config.stayMinutes * 60_000;
    while (episodeStarts.length > 0 && (episodeStarts[0] ?? cutoff) < cutoff) episodeStarts.shift();
    return episodeStarts.length;
  }

  async function restore(ctx: ExtensionContext, back: Back, reason: string) {
    const current: Ref | undefined = ctx.model ? { provider: ctx.model.provider, id: ctx.model.id } : undefined;
    if (back.rung !== undefined && sameRef(current, back.rung)) {
      const primary = ctx.modelRegistry.find(back.primary.provider, back.primary.id);
      if (primary) await pi.setSessionModel(primary);
      if (pi.getThinkingLevel() === back.setLevel) pi.setSessionThinkingLevel(back.primaryLevel);
      ctx.ui.notify(`Refusal fallback ${reason}: back on ${fmt(back.primary)} (${back.primaryLevel})`, "info");
    } else if (back.rung !== undefined) {
      ctx.ui.notify(`Refusal fallback ${reason}: the model was changed meanwhile, so it stays on ${current ? fmt(current) : "the current model"}`, "info");
    }
    saveState({ active: false });
  }

  async function finish(ctx: ExtensionContext, reason: string) {
    const ended = episode;
    episode = undefined;
    if (!ended) return;
    const current: Ref | undefined = ctx.model ? { provider: ctx.model.provider, id: ctx.model.id } : undefined;
    const declines = recentEpisodes();
    const soonAfterStay = lastStay !== undefined && Date.now() - lastStay.endedAt < config.stayMinutes * 60_000;
    if (ended.answered && ended.rung !== undefined && sameRef(current, ended.rung)
      && (declines >= config.stayAfterEpisodes || soonAfterStay)) {
      const minutes = soonAfterStay && lastStay ? Math.min(lastStay.minutes * 2, config.maxStayMinutes) : config.stayMinutes;
      stay = { primary: ended.primary, primaryLevel: ended.primaryLevel, rung: ended.rung, setLevel: ended.setLevel,
        until: Date.now() + minutes * 60_000, minutes };
      saveState({ active: true, primary: stay.primary, primaryLevel: stay.primaryLevel, rung: stay.rung, until: stay.until, minutes });
      ctx.ui.notify(`Refusal fallback: ${fmt(ended.primary)} keeps declining (${declines} turns within ${config.stayMinutes} min${soonAfterStay ? ", again soon after a stay" : ""}), so the session stays on ${fmt(ended.rung)} for ${minutes} min, until ${clock(stay.until)} UTC, then returns to ${fmt(ended.primary)}`, "warning");
      return;
    }
    await restore(ctx, ended, reason);
  }

  // A declined turn goes down the chain without its own model and the one that declined it. When its own model declined
  // it, or for a chain retry (no declinedBy), primaryRetries re-runs on that model at its level come first.
  function rungsFor(primary: Ref, level: Level, declinedBy?: Ref): Rung[] {
    const times = declinedBy === undefined || sameModel(declinedBy, primary) ? config.primaryRetries : 0;
    return [...Array.from({ length: times }, () => ({ ...primary, level })),
      ...config.chain.filter((rung) => !sameModel(rung, primary) && !sameModel(rung, declinedBy))];
  }

  function armRetry() {
    if (retryTimer) clearTimeout(retryTimer);
    retryTimer = undefined;
    if (!pendingRetry) return;
    retryTimer = setTimeout(() => { void fireRetry().catch(() => undefined); }, Math.max(1_000, pendingRetry.at - Date.now()));
    (retryTimer as { unref?: () => void }).unref?.();
  }

  async function fireRetry() {
    const due = pendingRetry;
    const ctx = lastCtx;
    if (!due || !ctx || Date.now() < due.at - 500) return;
    if (episode || (!ctx.isIdle() && !settleMissed)) {
      due.at = Date.now() + 60_000;
      armRetry();
      return;
    }
    pendingRetry = undefined;
    if (retryTimer) clearTimeout(retryTimer);
    retryTimer = undefined;
    stay = undefined;
    episode = { primary: due.primary, primaryLevel: due.primaryLevel, refusedOn: [], rungs: rungsFor(due.primary, due.primaryLevel),
      original: due.original, toolCalls: due.toolCalls, started: false, answered: false, retries: due.retries };
    await reopenGoal(ctx);
    await advance(ctx, episode);
  }

  async function advance(ctx: ExtensionContext, active: Episode) {
    for (let rung = active.rungs.shift(); rung !== undefined; rung = active.rungs.shift()) {
      const model = ctx.modelRegistry.find(rung.provider, rung.id);
      // A re-run on the turn's own model switches to it too: each switch clears senpi's policy-refusal streak, which
      // would otherwise hold the re-sent turn for a person after that model's second refusal.
      if (!model || !(await pi.setSessionModel(model))) continue;
      if (rung.level) pi.setSessionThinkingLevel(rung.level);
      const level = pi.getThinkingLevel();
      // Such a re-run sets no rung, so the episode neither stays on its own model nor switches back to it.
      const onPrimary = sameModel(rung, active.primary);
      active.rung = onPrimary ? undefined : rung;
      active.setLevel = level;
      active.started = false;
      saveState({ active: true, primary: active.primary, primaryLevel: active.primaryLevel, rung: active.rung });
      const declined = active.refusedOn[active.refusedOn.length - 1];
      const target = onPrimary ? `${fmt(rung)} (${level}) again` : `${fmt(rung)} (${level}), then back to ${fmt(active.primary)}`;
      ctx.ui.notify(declined
        ? `Policy refusal on ${fmt(declined)}: re-running this turn on ${target}`
        : `Refusal fallback retry ${active.retries}: re-running the declined turn on ${target}`, "warning");
      pi.sendUserMessage(resendContent(active, rung, level, onPrimary), ctx.isIdle() ? undefined : { deliverAs: "followUp" });
      return;
    }
    episode = undefined;
    const delay = config.retryDelaysMinutes[active.retries];
    const declinedBy = active.refusedOn.map(fmt).join(", ") || "every model";
    if (delay !== undefined) {
      pendingRetry = { primary: active.primary, primaryLevel: active.primaryLevel, original: active.original, toolCalls: active.toolCalls,
        retries: active.retries + 1, at: Date.now() + delay * 60_000 };
      ctx.ui.notify(`Refusal fallback: ${declinedBy} declined this turn; trying the chain again in ${delay} min (retry ${active.retries + 1} of ${config.retryDelaysMinutes.length})`, "warning");
      await restore(ctx, active, "paused");
      armRetry();
      return;
    }
    ctx.ui.notify(`Refusal fallback exhausted: ${declinedBy} declined this turn after ${active.retries} retries`, "warning");
    await restore(ctx, active, "exhausted");
  }

  function cancelDeclineWatchdog() {
    if (declineWatchdog) clearTimeout(declineWatchdog);
    declineWatchdog = undefined;
  }

  pi.on("session_shutdown", async () => {
    cancelDeclineWatchdog();
    pendingDecline = undefined;
    lastCtx = undefined;
  });

  pi.on("session_start", async (_event, ctx) => {
    cancelDeclineWatchdog();
    pendingDecline = undefined;
    settleMissed = false;
    lastCtx = ctx;
    watchGoalStore(ctx);
    scheduleGoalCheck(0);
    pi.appendEntry(LOADED_ENTRY, { version: VERSION, chain: config.chain.map(selector), cwdPrefixes: config.cwdPrefixes,
      stayAfterEpisodes: config.stayAfterEpisodes, stayMinutes: config.stayMinutes, maxStayMinutes: config.maxStayMinutes,
      retryDelaysMinutes: config.retryDelaysMinutes, softRefusals: config.softRefusals, primaryRetries: config.primaryRetries },
      { startupBookkeeping: true });
    for (const timestamp of await ctx.sessionManager.reduceHistory(SOFT_HISTORY)) softRefused.add(timestamp);
    const first: Ref | undefined = await ctx.sessionManager.reduceHistory(FIRST_MODEL);
    const startModel: Ref | undefined = first ?? (ctx.model ? { provider: ctx.model.provider, id: ctx.model.id } : undefined);
    homeModel = config.homeModel ?? (startModel && startModel.id.includes("claude") ? startModel : undefined);
    const saved: Saved | undefined = await ctx.sessionManager.reduceHistory(LATEST_STATE);
    if (saved?.retry) {
      pendingRetry = saved.retry;
      armRetry();
    }
    const current: Ref | undefined = ctx.model ? { provider: ctx.model.provider, id: ctx.model.id } : undefined;
    if (!saved?.active || !saved.primary || !saved.rung || !sameRef(current, saved.rung)) {
      if (config.homeModel && !sameModel(current, config.homeModel)) {
        const home = ctx.modelRegistry.find(config.homeModel.provider, config.homeModel.id);
        if (home && (await pi.setSessionModel(home))) {
          if (config.homeLevel) pi.setSessionThinkingLevel(config.homeLevel);
          ctx.ui.notify(`Refusal fallback: switched session to configured home model ${fmt(config.homeModel)} (${config.homeLevel ?? pi.getThinkingLevel()})`, "info");
        }
      } else if (config.homeModel && sameModel(current, config.homeModel) && config.homeLevel && pi.getThinkingLevel() !== config.homeLevel) {
        pi.setSessionThinkingLevel(config.homeLevel);
      }
      return;
    }
    if (saved.until !== undefined && saved.until > Date.now()) {
      stay = { primary: saved.primary, primaryLevel: saved.primaryLevel ?? pi.getThinkingLevel(), rung: saved.rung,
        until: saved.until, minutes: saved.minutes ?? config.stayMinutes };
      return;
    }
    const primary = ctx.modelRegistry.find(saved.primary.provider, saved.primary.id);
    if (primary && (await pi.setSessionModel(primary)) && saved.primaryLevel) pi.setSessionThinkingLevel(saved.primaryLevel);
    saveState({ active: false });
    ctx.ui.notify(`Refusal fallback: session reopened mid-fallback, back on ${fmt(saved.primary)}`, "info");
  });

  pi.on("context", (event: { messages: Msg[] }) => {
    if (softRefused.size === 0) return undefined;
    return { messages: event.messages.filter((m) => !(m.role === "assistant" && m.timestamp !== undefined && softRefused.has(m.timestamp))) };
  }, { mutatesMessages: false });

  pi.on("session_compact", (event: { accepted?: boolean }) => {
    if (event.accepted && stay) stay.until = Math.min(stay.until, Date.now());
  });

  pi.on("agent_start", (_event, ctx) => {
    lastCtx = ctx;
    pendingDecline = undefined;
    settleMissed = false;
    if (episode) episode.started = true;
    else if (ctx.model) runStart = { model: { provider: ctx.model.provider, id: ctx.model.id }, level: pi.getThinkingLevel() };
  });

  pi.on("agent_end", async (event: { messages: Msg[]; failure?: { category?: string } }, ctx: ExtensionContext) => {
    lastCtx = ctx;
    const lastAssistant = [...event.messages].reverse().find((m) => m.role === "assistant");
    const soft = config.softRefusals && isSoftRefusal(lastAssistant);
    const refused = event.failure?.category === "policy_refusal" || isPolicyRefusal(lastAssistant) || soft;
    if (soft && lastAssistant?.timestamp !== undefined && !softRefused.has(lastAssistant.timestamp)) {
      softRefused.add(lastAssistant.timestamp);
      pi.appendEntry(SOFT_ENTRY, { timestamp: lastAssistant.timestamp, model: `${lastAssistant.provider}/${lastAssistant.model}` });
    }
    // A correction run can come before the episode's deferred re-send; its outcome is not the re-run's, so the episode
    // waits for the re-send instead of ending or moving on.
    if (episode && startedByCorrection(event.messages)) return;
    if (!refused) {
      pendingDecline = undefined;
      if (episode && lastAssistant && lastAssistant.stopReason !== "error" && lastAssistant.stopReason !== "aborted") episode.answered = true;
      return;
    }
    const declinedBy: Ref | undefined = lastAssistant?.provider && lastAssistant.model
      ? { provider: lastAssistant.provider, id: lastAssistant.model } : episode?.rung ?? stay?.rung ?? runStart?.model;
    pendingDecline = { declinedBy, original: originalInput(event.messages), toolCalls: toolCallsSince(event.messages) };
    scheduleGoalCheck(1500);
    armDeclineWatchdog();
  });

  // senpi holds automatic turns under a blocked_by_history hold after two policy refusals in a row on one model, and the
  // goal continuation queued behind that hold keeps the session from settling, so agent_settled never runs and the
  // session waits for a person (17 Dec 03:47 UTC: 9 h and 62 held monitor wakes). A model switch clears the hold, so a
  // decline that agent_settled has not taken over after config.declineWatchdogMs is handled the same way from a timer.
  // settleMissed then marks that the declined turn's own agent_settled may still arrive late, and that ctx.isIdle()
  // stays false until a new turn starts.
  function armDeclineWatchdog() {
    cancelDeclineWatchdog();
    const watched = pendingDecline;
    declineWatchdog = setTimeout(() => {
      declineWatchdog = undefined;
      const ctx = lastCtx;
      if (!ctx || pendingDecline !== watched) return;
      settleMissed = true;
      void handleDecline(ctx).catch((error: unknown) =>
        lastCtx?.ui.notify(`Refusal fallback could not re-run the declined turn: ${String(error)}`, "warning"));
    }, config.declineWatchdogMs);
    declineWatchdog.unref?.();
  }

  async function handleDecline(ctx: ExtensionContext) {
    const decline = pendingDecline;
    if (!decline) return;
    pendingDecline = undefined;
    cancelDeclineWatchdog();
    if (!episode) {
      // A refusal while staying on a fallback still returns to the model the session came from; with no recorded
      // run start (the extension loaded mid-run) the model that declined is the one to come back to.
      const primary = stay?.primary ?? runStart?.model ?? decline.declinedBy;
      if (!primary) return;
      const primaryLevel = stay?.primaryLevel ?? runStart?.level ?? pi.getThinkingLevel();
      episodeStarts.push(Date.now());
      episode = { primary, primaryLevel, refusedOn: [], rungs: rungsFor(primary, primaryLevel, decline.declinedBy),
        original: decline.original, toolCalls: [], started: false, answered: false, retries: 0 };
      stay = undefined;
    }
    const active = episode;
    active.started = false;
    active.answered = false;
    active.refusedOn.push(decline.declinedBy ?? active.primary);
    active.toolCalls.push(...decline.toolCalls);
    await reopenGoal(ctx);
    await advance(ctx, active);
  }

  pi.on("agent_settled", async (_event, ctx) => {
    lastCtx = ctx;
    if (pendingDecline) {
      await handleDecline(ctx);
      return;
    }
    if (settleMissed) {
      settleMissed = false;
      if (episode && !episode.started) return;
    }
    if (episode) {
      if (episode.answered || !episode.started) await finish(ctx, episode.answered ? "done" : "not run");
    } else if (stay && Date.now() >= stay.until) {
      const over = stay;
      stay = undefined;
      lastStay = { endedAt: Date.now(), minutes: over.minutes };
      await restore(ctx, over, "stay over");
    }
    if (pendingRetry && Date.now() >= pendingRetry.at) await fireRetry();
  });

  pi.on("turn_end", async (_event, ctx: ExtensionContext) => {
    lastCtx = ctx;
    if (episode || pendingDecline) return;
    if (stay) {
      if (Date.now() < stay.until) return;
      const over = stay;
      stay = undefined;
      lastStay = { endedAt: Date.now(), minutes: over.minutes };
      await restore(ctx, over, "stay over");
      return;
    }
    const current: Ref | undefined = ctx.model ? { provider: ctx.model.provider, id: ctx.model.id } : undefined;
    if (!homeModel || config.returnAfterMinutes <= 0 || !current || sameModel(current, homeModel)) {
      offHomeSince = undefined;
      return;
    }
    offHomeSince ??= Date.now();
    const minutes = (Date.now() - offHomeSince) / 60_000;
    if (minutes < config.returnAfterMinutes) return;
    const home = ctx.modelRegistry.find(homeModel.provider, homeModel.id);
    if (!home || !(await pi.setSessionModel(home))) return;
    if (config.homeLevel) pi.setSessionThinkingLevel(config.homeLevel);
    offHomeSince = undefined;
    ctx.ui.notify(`Refusal fallback: back on ${fmt(homeModel)} after ${Math.round(minutes)} min on ${fmt(current)} (availability fallback)`, "info");
  });
}
