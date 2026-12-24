const RUN = "/srv/qubes-lab/runs/completion-20261212"
const SSHO = ["-o", "BatchMode=yes", "-o", "ConnectTimeout=15", "-o", "ControlMaster=no", "-o", "ControlPath=none"]
const BRIEFS = "/home/user/sec/ledger/briefs"

const MODELS = {
  // Direct Anthropic models restored (no OpenRouter): use ai-gateway-anthropic/claude-sonnet-5-6 for claude-prose.
  architect: ["openai/gpt-6.3-astra", "max"],
  artistry: ["openai/gpt-6.3-astra", "max"],
  ultrabrain: ["openai/gpt-6.3-astra", "max"],
  "claude-prose": ["ai-gateway-anthropic/claude-sonnet-5-6", "high"],
  "unspecified-high": ["openai/gpt-6.3-astra", "max"],
  "unspecified-low": ["openai/gpt-6.3-astra", "high"],
  "deep-high": ["openai/gpt-6.3-astra", "max"],
  "deep-low": ["openai/gpt-6.3-astra", "high"],
  "gemini-neon": ["ai-gateway/gemini/gemini-4-neon", "xhigh"],
  "gemini-carbon": ["ai-gateway/gemini/gemini-4-carbon", "high"],
}

const hasModel = (key) => typeof key === "string" && Object.hasOwn(MODELS, key)

export function categoryOf(brief) {
  const m = /^\s*[-*]?\s*\**category\**\s*[:=]\s*\**\s*`?([a-z0-9-]+)`?\**\s*(?:$|\s)/im.exec(brief)
  return m && hasModel(m[1]) ? m[1] : "architect"
}

export function modelsFor(category) {
  const [model, think] = hasModel(category) ? MODELS[category] : MODELS.architect
  const verifier = model.includes("gemini") ? ["openai/gpt-6.3-astra", "high"] : ["ai-gateway/gemini/gemini-4-neon", "xhigh"]
  return { model, think, vmodel: verifier[0], vthink: verifier[1] }
}

async function laneNameFree(id) {
  const remote = await Bun.$`ssh ${SSHO} aws2 ${`test -e /srv/lanes/${id} || test -e /srv/lanes/${id}-ver`}`.nothrow().quiet()
  const lab = await Bun.$`ssh ${SSHO} aws ${`test -e ${RUN}/${id}/STATUS || test -e ${RUN}/${id}-ver/STATUS`}`.nothrow().quiet()
  return remote.exitCode !== 0 && lab.exitCode !== 0
}

function sq(s) {
  return "'" + String(s).replace(/'/g, "'\\''") + "'"
}

export async function launchBriefs(ids, { planDir, dryRun = false, categories = {} } = {}) {
  if (typeof planDir !== "string" || !/^[A-Za-z0-9._/-]+$/.test(planDir)) {
    throw new Error("invalid planDir")
  }
  const rows = []
  for (const id of ids) {
    if (!/^[A-Za-z0-9._-]+$/.test(id)) { rows.push({ id, result: "bad id" }); continue }
    const fetched = await Bun.$`ssh ${SSHO} aws ${`cat -- ${sq(`${planDir}/briefs/${id}.md`)}`}`.nothrow().quiet()
    if (fetched.exitCode !== 0 || fetched.stdout.length < 200) { rows.push({ id, result: "brief missing or too short" }); continue }
    const brief = fetched.stdout.toString()
    const category = hasModel(categories[id]) ? categories[id] : categoryOf(brief)
    const m = modelsFor(category)
    if (!(await laneNameFree(id))) { rows.push({ id, category, result: "lane name already used, skipped" }); continue }
    const file = `${BRIEFS}/${id}.prompt.md`
    await Bun.write(file, brief)
    if (dryRun) { rows.push({ id, category, ...m, result: "dry run" }); continue }
    const r = await Bun.$`bash /home/user/sec/ledger/remote_chain.sh ${id} ${m.model} ${m.think} ${m.vmodel} ${m.vthink} ${file}`.nothrow().quiet()
    rows.push({ id, category, ...m, result: r.exitCode === 0 ? r.stdout.toString().trim() : `failed: ${r.stderr.toString().trim().slice(0, 200)}` })
  }
  return rows
}
