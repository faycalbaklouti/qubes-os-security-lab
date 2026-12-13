// Re-run a turn that the model declined under its provider's usage policy on the next model of a configured
// chain (default: Gemini 4 Neon at xhigh), then switch back to the model the turn started on. senpi itself
// never moves a policy refusal to a fallback model; this extension does it for the sessions in its scope.
// When the starting model declines stayAfterEpisodes turns within stayMinutes (its history likely holds what it
// refuses), the session stays on the model that answered for stayMinutes before switching back, instead of
// asking the declining model again each turn; senpi holds a session after two refusals in a row on one model.
// Config: <agent dir>/refusal-fallback.json {"enabled", "cwdPrefixes", "chain", "stayAfterEpisodes", "stayMinutes"};
// REFUSAL_FALLBACK_CHAIN / REFUSAL_FALLBACK_SCOPE / REFUSAL_FALLBACK_STAY ("<episodes>:<minutes>") override them.
import type { ExtensionAPI, ExtensionContext } from "@code-yeongyu/senpi";
import { existsSync, readFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

const LEVELS = ["off", "minimal", "low", "medium", "high", "xhigh", "max"] as const;
type Level = (typeof LEVELS)[number];
type Ref = { provider: string; id: string };
type Rung = Ref & { level?: Level };
type Part = { type: string; text?: string; name?: string; arguments?: unknown };
type Msg = { role: string; content?: string | Part[]; stopReason?: string; stopDetails?: { type?: string };
  errorMessage?: string; failureSource?: string; provider?: string; model?: string };
type Episode = { primary: Ref; primaryLevel: Level; refusedOn: Ref[]; rungs: Rung[]; rung?: Rung; setLevel?: Level;
  original: Part[]; toolCalls: string[]; started: boolean; answered: boolean };
type Saved = { active: boolean; primary?: Ref; primaryLevel?: Level; rung?: Rung; until?: number };
type Stay = { primary: Ref; primaryLevel: Level; rung: Rung; setLevel?: Level; until: number };
type Config = { enabled: boolean; cwdPrefixes: string[]; chain: Rung[]; stayAfterEpisodes: number; stayMinutes: number };

const VERSION = "2026-12-13.2";
const STATE_ENTRY = "refusal-fallback.state";
const LOADED_ENTRY = "refusal-fallback.loaded";
// senpi's isClassifierRefusal test (2026.12.x): typed refusal stops, or the policy notice as error text. Gemini's safety
// finish reasons are added: senpi reports them only as the plain error "Provider stopped with: <reason>".
const POLICY_REFUSAL_PATTERNS = [
  /This request triggered restrictions on [\s\S]+? and was blocked under Anthropic's Usage Policy\b/i,
  /\bsafeguards flagged this (?:message|session)\b/i,
  /\bflagged for possible cybersecurity risk\b/i,
  /^Provider stopped with: (?:SAFETY|PROHIBITED_CONTENT|BLOCKLIST|SPII|IMAGE_SAFETY|IMAGE_PROHIBITED_CONTENT)\b/,
];
const LATEST_STATE = {
  initial: (): Saved | undefined => undefined,
  add: (latest: Saved | undefined, entry: { type?: string; customType?: string; data?: Saved }) =>
    entry.type === "custom" && entry.customType === STATE_ENTRY ? entry.data : latest,
};

const isLevel = (value: string | undefined): value is Level => LEVELS.some((level) => level === value);
const fmt = (ref: Ref) => `${ref.provider}/${ref.id}`;
const selector = (rung: Rung) => (rung.level ? `${fmt(rung)}:${rung.level}` : fmt(rung));

function parseRung(selector: string): Rung | undefined {
  const match = /^([^/\s]+)\/([^:\s]+)(?::(\w+))?$/.exec(selector.trim());
  if (!match || !match[1] || !match[2]) return undefined;
  return isLevel(match[3]) ? { provider: match[1], id: match[2], level: match[3] } : { provider: match[1], id: match[2] };
}

function loadConfig(): Config {
  const agentDir = process.env.SENPI_CODING_AGENT_DIR ?? process.env.PI_CODING_AGENT_DIR ?? join(homedir(), ".omo", "agent");
  const path = join(agentDir, "refusal-fallback.json");
  const raw: { enabled?: boolean; cwdPrefixes?: string[]; chain?: string[]; stayAfterEpisodes?: number; stayMinutes?: number } =
    existsSync(path) ? JSON.parse(readFileSync(path, "utf8")) : {};
  const chain = process.env.REFUSAL_FALLBACK_CHAIN?.split(",") ?? raw.chain ?? [];
  const [stayEpisodes, stayMinutes] = process.env.REFUSAL_FALLBACK_STAY?.split(":").map(Number) ?? [];
  return {
    enabled: raw.enabled ?? process.env.REFUSAL_FALLBACK_CHAIN !== undefined,
    cwdPrefixes: process.env.REFUSAL_FALLBACK_SCOPE?.split(":") ?? raw.cwdPrefixes ?? [],
    chain: chain.map(parseRung).filter((rung): rung is Rung => rung !== undefined),
    stayAfterEpisodes: stayEpisodes ?? raw.stayAfterEpisodes ?? 2,
    stayMinutes: stayMinutes ?? raw.stayMinutes ?? 30,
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

function lastInputIndex(messages: Msg[]): number {
  for (let i = messages.length - 1; i >= 0; i--) if (messages[i]?.role === "user") return i;
  for (let i = messages.length - 1; i >= 0; i--) if (messages[i]?.role === "custom") return i;
  return -1;
}

function originalInput(messages: Msg[]): Part[] {
  const input = messages[lastInputIndex(messages)];
  const kept = parts(input?.content).filter((part) => part.type === "text" || part.type === "image");
  return kept.length > 0 ? kept
    : [{ type: "text", text: "(The declined input could not be recovered; continue the task you were working on.)" }];
}

function toolCallsSince(messages: Msg[]): string[] {
  return messages.slice(Math.max(0, lastInputIndex(messages))).filter((m) => m.role === "assistant")
    .flatMap((m) => parts(m.content)).filter((part) => part.type === "toolCall")
    .map((part) => `${part.name ?? "tool"} ${JSON.stringify(part.arguments ?? {}).slice(0, 160)}`);
}

function resendContent(episode: Episode, rung: Rung, level: Level): Part[] {
  const ran = episode.toolCalls.length > 0 ? episode.toolCalls.slice(0, 12).map((call) => `- ${call}`).join("\n") : "- none";
  const note = [
    `[refusal-fallback] ${episode.refusedOn.map(fmt).join(", then ")} declined the previous attempt at this turn under the provider's usage policy.`,
    `This turn now runs on ${fmt(rung)} (thinking ${level}); the session returns to ${fmt(episode.primary)} after it.`,
    `Report work from this turn as done by ${fmt(rung)}, not by ${fmt(episode.primary)}.`,
    "Tool calls that already ran in the declined attempt (their results may be missing from context; check before repeating anything with side effects):",
    ran, "", "Original message:",
  ].join("\n");
  return [{ type: "text", text: note }, ...episode.original];
}

export default function refusalFallback(pi: ExtensionAPI) {
  const config = loadConfig();
  const disabled = process.env.SENPI_NO_FALLBACK === "1" || process.argv.includes("--no-model-fallback");
  const inScope = config.cwdPrefixes.some((prefix) => prefix === "*" || pi.cwd === prefix || pi.cwd.startsWith(`${prefix}/`));
  if (!config.enabled || disabled || !inScope || config.chain.length === 0) return;

  let runStart: { model: Ref; level: Level } | undefined;
  let episode: Episode | undefined;
  let stay: Stay | undefined;
  const episodeStarts: number[] = [];

  function recentEpisodes(): number {
    const cutoff = Date.now() - config.stayMinutes * 60_000;
    while (episodeStarts.length > 0 && (episodeStarts[0] ?? cutoff) < cutoff) episodeStarts.shift();
    return episodeStarts.length;
  }

  async function restore(ctx: ExtensionContext, back: { primary: Ref; primaryLevel: Level; rung?: Rung; setLevel?: Level }, reason: string) {
    const current: Ref | undefined = ctx.model ? { provider: ctx.model.provider, id: ctx.model.id } : undefined;
    if (back.rung !== undefined && current?.id === back.rung.id) {
      const primary = ctx.modelRegistry.find(back.primary.provider, back.primary.id);
      if (primary) await pi.setModel(primary);
      if (pi.getThinkingLevel() === back.setLevel) pi.setThinkingLevel(back.primaryLevel);
      ctx.ui.notify(`Refusal fallback ${reason}: back on ${fmt(back.primary)} (${back.primaryLevel})`, "info");
    } else if (back.rung !== undefined) {
      ctx.ui.notify(`Refusal fallback ${reason}: the model was changed meanwhile, so it stays on ${current ? fmt(current) : "the current model"}`, "info");
    }
    pi.appendEntry(STATE_ENTRY, { active: false });
  }

  async function finish(ctx: ExtensionContext, reason: string) {
    const ended = episode;
    episode = undefined;
    if (!ended) return;
    const declines = recentEpisodes();
    if (ended.answered && ended.rung !== undefined && ctx.model?.id === ended.rung.id && declines >= config.stayAfterEpisodes) {
      stay = { primary: ended.primary, primaryLevel: ended.primaryLevel, rung: ended.rung, setLevel: ended.setLevel,
        until: Date.now() + config.stayMinutes * 60_000 };
      pi.appendEntry(STATE_ENTRY, { active: true, primary: stay.primary, primaryLevel: stay.primaryLevel, rung: stay.rung, until: stay.until });
      ctx.ui.notify(`Refusal fallback: ${fmt(ended.primary)} declined ${declines} turns within ${config.stayMinutes} minutes, so the session stays on ${fmt(ended.rung)} until ${new Date(stay.until).toISOString().slice(11, 16)} UTC, then returns to ${fmt(ended.primary)}`, "warning");
      return;
    }
    await restore(ctx, ended, reason);
  }

  async function advance(ctx: ExtensionContext, active: Episode) {
    for (let rung = active.rungs.shift(); rung !== undefined; rung = active.rungs.shift()) {
      const model = ctx.modelRegistry.find(rung.provider, rung.id);
      if (!model || !(await pi.setModel(model))) continue;
      if (rung.level) pi.setThinkingLevel(rung.level);
      const level = pi.getThinkingLevel();
      active.rung = rung;
      active.setLevel = level;
      active.started = false;
      pi.appendEntry(STATE_ENTRY, { active: true, primary: active.primary, primaryLevel: active.primaryLevel, rung });
      ctx.ui.notify(`Policy refusal on ${fmt(active.refusedOn[active.refusedOn.length - 1] ?? active.primary)}: re-running this turn on ${fmt(rung)} (${level}), then back to ${fmt(active.primary)}`, "warning");
      pi.sendUserMessage(resendContent(active, rung, level), { deliverAs: "steer" });
      return;
    }
    ctx.ui.notify(`Refusal fallback exhausted: ${active.refusedOn.map(fmt).join(", ")} declined this turn`, "warning");
    await finish(ctx, "exhausted");
  }

  pi.on("session_start", async (_event, ctx) => {
    pi.appendEntry(LOADED_ENTRY, { version: VERSION, chain: config.chain.map(selector), cwdPrefixes: config.cwdPrefixes,
      stayAfterEpisodes: config.stayAfterEpisodes, stayMinutes: config.stayMinutes }, { startupBookkeeping: true });
    const saved: Saved | undefined = await ctx.sessionManager.reduceHistory(LATEST_STATE);
    if (!saved?.active || !saved.primary || !saved.rung || ctx.model?.id !== saved.rung.id) return;
    const primary = ctx.modelRegistry.find(saved.primary.provider, saved.primary.id);
    if (primary && (await pi.setModel(primary)) && saved.primaryLevel) pi.setThinkingLevel(saved.primaryLevel);
    pi.appendEntry(STATE_ENTRY, { active: false });
    ctx.ui.notify(`Refusal fallback: session reopened mid-fallback, back on ${fmt(saved.primary)}`, "info");
  });

  pi.on("agent_start", (_event, ctx) => {
    if (episode) episode.started = true;
    else if (ctx.model) runStart = { model: { provider: ctx.model.provider, id: ctx.model.id }, level: pi.getThinkingLevel() };
  });

  pi.on("agent_end", async (event: { messages: Msg[]; failure?: { category?: string } }, ctx: ExtensionContext) => {
    const lastAssistant = [...event.messages].reverse().find((m) => m.role === "assistant");
    const refused = event.failure?.category === "policy_refusal" || isPolicyRefusal(lastAssistant);
    if (episode && !refused) {
      episode.answered = true;
      return;
    }
    if (!refused) return;
    const declinedBy: Ref | undefined = lastAssistant?.provider && lastAssistant.model
      ? { provider: lastAssistant.provider, id: lastAssistant.model } : episode?.rung ?? stay?.rung ?? runStart?.model;
    if (!episode) {
      // A refusal while staying on a fallback still returns to the model the session came from; with no recorded
      // run start (the extension loaded mid-run) the model that declined is the one to come back to.
      const primary = stay?.primary ?? runStart?.model ?? declinedBy;
      if (!primary) return;
      episodeStarts.push(Date.now());
      episode = { primary, primaryLevel: stay?.primaryLevel ?? runStart?.level ?? pi.getThinkingLevel(), refusedOn: [],
        rungs: config.chain.filter((rung) => rung.id !== primary.id && rung.id !== declinedBy?.id),
        original: originalInput(event.messages), toolCalls: [], started: false, answered: false };
      stay = undefined;
    }
    episode.refusedOn.push(declinedBy ?? episode.primary);
    episode.toolCalls.push(...toolCallsSince(event.messages));
    await advance(ctx, episode);
  });

  pi.on("agent_settled", async (_event, ctx) => {
    if (episode) {
      if (episode.answered || !episode.started) await finish(ctx, episode.answered ? "done" : "not run");
    } else if (stay && Date.now() >= stay.until) {
      const over = stay;
      stay = undefined;
      await restore(ctx, over, "stay over");
    }
  });
}
