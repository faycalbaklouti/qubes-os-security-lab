// Test-only provider for the refusal-fallback end-to-end checks; never installed globally.
// Models named refuser* always end with a typed usage-policy refusal; answerer replies with the last user text.
import type { ExtensionAPI } from "@code-yeongyu/senpi";
import { createAssistantMessageEventStream } from "@earendil-works/pi-ai";

const MODELS = ["refuser", "refuser2", "refuser3", "answerer"];

function lastUserText(messages: { role: string; content?: unknown }[]): string {
  const last = [...messages].reverse().find((m) => m.role === "user");
  if (!last) return "";
  if (typeof last.content === "string") return last.content;
  return Array.isArray(last.content)
    ? last.content.map((part: { type?: string; text?: string }) => (part.type === "text" ? part.text ?? "" : "")).join("\n")
    : "";
}

export default function refusalSim(pi: ExtensionAPI) {
  pi.registerProvider("refusal-sim", {
    name: "Refusal simulator (test only)",
    baseUrl: "http://127.0.0.1:9",
    apiKey: "refusal-sim-local",
    api: "refusal-sim",
    models: MODELS.map((id) => ({
      id, name: `refusal-sim ${id}`, reasoning: true, input: ["text"],
      cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0 }, contextWindow: 200000, maxTokens: 8192,
    })),
    streamSimple: (model, context) => {
      const stream = createAssistantMessageEventStream();
      const output = {
        role: "assistant", content: [] as { type: "text"; text: string }[], api: model.api, provider: model.provider, model: model.id,
        usage: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, totalTokens: 0, cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, total: 0 } },
        stopReason: "pending", timestamp: Date.now(),
      } as any;
      queueMicrotask(() => {
        stream.push({ type: "start", partial: output });
        if (model.id.startsWith("refuser")) {
          const explanation = `refusal-sim/${model.id} declined this request (simulated usage-policy refusal)`;
          output.stopReason = "error";
          output.stopDetails = { type: "refusal", explanation };
          output.errorMessage = explanation;
          stream.push({ type: "error", reason: "error", error: output });
        } else {
          const text = `SIM-ANSWER from ${model.id}; last user text: ${lastUserText(context.messages).slice(0, 400)}`;
          output.content.push({ type: "text", text });
          stream.push({ type: "text_start", contentIndex: 0, partial: output });
          stream.push({ type: "text_delta", contentIndex: 0, delta: text, partial: output });
          stream.push({ type: "text_end", contentIndex: 0, content: text, partial: output });
          output.stopReason = "stop";
          stream.push({ type: "done", reason: "stop", message: output });
        }
        stream.end();
      });
      return stream;
    },
  });
}
