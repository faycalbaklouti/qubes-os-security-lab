// omo blocks an active goal whenever a turn ends on a provider policy refusal, and only a person's /goal resume
// reopens it, although senpi leaves the refused turn out of every later request. In a session under SCOPE that has a
// goal, this reopens a goal blocked for exactly that reason (at most MAX_PER_HOUR times an hour) after moving the
// session to google/gemini-4-neon. A session without a goal file, which is every task child, is never touched.
// Never use pi.setModel here: in senpi 5.1.x it also rewrites the shared default model in settings.json.
// The goal store lock and rewrite follow ~/.omo/agent/extensions/refusal-fallback.ts, which writes the same file.
import type { ExtensionAPI, ExtensionContext } from "@code-yeongyu/senpi";
import { createHash, randomUUID } from "node:crypto";
import { existsSync } from "node:fs";
import { mkdir, readFile, rename, rm, stat, writeFile } from "node:fs/promises";
import { homedir } from "node:os";
import { basename, dirname, join } from "node:path";

export const SCOPE = "/home/user/graphics-virtualization";
export const POLICY_BLOCK_REASON = "provider policy rejection ended the turn";
export const TARGET = { provider: "google", id: "gemini-4-neon", level: "xhigh" } as const;
export const MAX_PER_HOUR = 3;
const HOUR_MS = 60 * 60_000;
const POLL_MS = 30_000;
const SETTLE_DELAY_MS = 5_000;
const LOCK_WAIT_MS = 5_000;
const LOCK_STALE_MS = 10_000;
const ENTRY = "goal-refusal-guard.reopened";

type Goal = Record<string, unknown> & { id?: unknown; status?: unknown; blockedReason?: unknown; updatedAt?: unknown };
type Store = Record<string, unknown> & { goal?: Goal | null };

export const inScope = (cwd: string) => cwd === SCOPE || cwd.startsWith(`${SCOPE}/`);

export function goalFile(ctx: ExtensionContext): string {
  const given = (ctx as { goalStoreFile?: string }).goalStoreFile;
  if (given) return given;
  const sessions = ctx.sessionManager;
  const agentDir = process.env.SENPI_CODING_AGENT_DIR ?? process.env.PI_CODING_AGENT_DIR ?? join(homedir(), ".omo", "agent");
  const cwd = (ctx as { cwd?: string }).cwd ?? "";
  const base = sessions.getSessionFile() === undefined
    ? join(agentDir, "extensions", "goal", "no-session", createHash("sha256").update(cwd).digest("hex").slice(0, 24))
    : join(sessions.getSessionDir(), "extensions", "goal");
  return join(base, `${encodeURIComponent(sessions.getSessionId())}.json`);
}

async function withGoalLock<T>(file: string, work: () => Promise<T>, lockWaitMs: number): Promise<T | "locked"> {
  const lock = join(dirname(file), `.goal-lock-${createHash("sha256").update(basename(file)).digest("hex").slice(0, 40)}`);
  const deadline = Date.now() + lockWaitMs;
  for (;;) {
    try {
      await mkdir(lock);
      break;
    } catch (error) {
      if ((error as { code?: string }).code !== "EEXIST") throw error;
      const age = await stat(lock).then((info) => Date.now() - info.mtimeMs, () => 0);
      if (age > LOCK_STALE_MS) await rm(lock, { recursive: true, force: true });
      else if (Date.now() >= deadline) return "locked";
      else await new Promise((resolve) => setTimeout(resolve, 100));
    }
  }
  try {
    return await work();
  } finally {
    await rm(lock, { recursive: true, force: true }).catch(() => undefined);
  }
}

const policyBlocked = (goal: Goal | null | undefined): goal is Goal =>
  !!goal && goal.status === "blocked" && goal.blockedReason === POLICY_BLOCK_REASON;

export async function reopenGoal(file: string, lockWaitMs = LOCK_WAIT_MS): Promise<"reopened" | "not-policy-blocked" | "locked"> {
  return withGoalLock(file, async () => {
    const store = JSON.parse(await readFile(file, "utf8")) as Store;
    const goal = store.goal;
    if (!policyBlocked(goal)) return "not-policy-blocked" as const;
    const updatedAt = Math.max(Math.trunc(Date.now() / 1000), (typeof goal.updatedAt === "number" ? goal.updatedAt : 0) + 1);
    const next: Goal = { ...goal, status: "active", updatedAt, lastStartedAt: updatedAt };
    delete next.blockedReason;
    delete next.blockedAt;
    const temp = join(dirname(file), `.goal-${randomUUID()}.tmp`);
    await writeFile(temp, `${JSON.stringify({ ...store, goal: next }, null, 2)}\n`, { encoding: "utf8", mode: 0o600 });
    await rename(temp, file);
    return "reopened" as const;
  }, lockWaitMs);
}

export function makeGuard(pi: ExtensionAPI, now: () => number = Date.now) {
  const reopens: number[] = [];
  let capNoticeFor: unknown;
  let timer: ReturnType<typeof setTimeout> | undefined;
  let poll: ReturnType<typeof setInterval> | undefined;
  let lastCtx: ExtensionContext | undefined;

  async function check(ctx: ExtensionContext): Promise<string> {
    const file = goalFile(ctx);
    if (!existsSync(file)) return "no-goal";
    const goal = (JSON.parse(await readFile(file, "utf8")) as Store).goal;
    if (!policyBlocked(goal)) return "not-policy-blocked";
    const at = now();
    const recent = reopens.filter((t) => at - t < HOUR_MS);
    if (recent.length >= MAX_PER_HOUR) {
      if (capNoticeFor !== goal.updatedAt) {
        capNoticeFor = goal.updatedAt;
        ctx.ui.notify(`Goal guard: the goal was blocked by a policy refusal again; it already reopened it ${recent.length} times in the last hour, so it waits for /goal resume`, "warning");
      }
      return "cap";
    }
    const current = (ctx as { model?: { provider?: string; id?: string } }).model;
    let switched = false;
    if (current?.provider !== TARGET.provider || current?.id !== TARGET.id) {
      const model = ctx.modelRegistry.find(TARGET.provider, TARGET.id);
      switched = !!model && !!(await (pi as unknown as { setSessionModel(m: unknown): Promise<boolean> }).setSessionModel(model));
      if (switched) (pi as unknown as { setSessionThinkingLevel(l: string): void }).setSessionThinkingLevel(TARGET.level);
    }
    const result = await reopenGoal(file);
    if (result !== "reopened") return result;
    reopens.push(at);
    (pi as { events?: { emit?: (channel: string, data: unknown) => void } }).events?.emit?.("goal_store_changed",
      { threadId: ctx.sessionManager.getSessionId() });
    pi.appendEntry(ENTRY, { goalId: goal.id, at, reopensInLastHour: recent.length + 1, movedTo: switched ? `${TARGET.provider}/${TARGET.id}` : null });
    ctx.ui.notify(`Goal guard: reopened the goal that a policy refusal blocked${switched ? `; this session now runs on ${TARGET.provider}/${TARGET.id}` : ""}`, "info");
    return "reopened";
  }

  const run = (ctx: ExtensionContext) =>
    check(ctx).catch((error: unknown) => ctx.ui.notify(`Goal guard could not check the goal: ${String(error)}`, "warning"));

  function schedule(ctx: ExtensionContext, delayMs: number) {
    lastCtx = ctx;
    if (timer) clearTimeout(timer);
    timer = setTimeout(() => {
      timer = undefined;
      void run(ctx);
    }, delayMs);
    timer.unref?.();
    if (!poll && existsSync(goalFile(ctx))) {
      poll = setInterval(() => {
        if (lastCtx) void run(lastCtx);
      }, POLL_MS);
      poll.unref?.();
    }
  }

  function stop() {
    if (timer) clearTimeout(timer);
    if (poll) clearInterval(poll);
    timer = undefined;
    poll = undefined;
  }

  return { check, schedule, stop };
}

export default function goalRefusalGuard(pi: ExtensionAPI) {
  if (!inScope(pi.cwd)) return;
  const guard = makeGuard(pi);
  pi.on("session_start", async (_event, ctx) => guard.schedule(ctx, SETTLE_DELAY_MS));
  pi.on("agent_settled", async (_event, ctx) => guard.schedule(ctx, SETTLE_DELAY_MS));
  pi.on("turn_end", async (_event, ctx) => guard.schedule(ctx, SETTLE_DELAY_MS));
  pi.on("session_shutdown", async () => guard.stop());
}
