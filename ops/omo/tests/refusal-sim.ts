// Test-only provider for the refusal-fallback end-to-end checks; never installed globally.
// refuser* end with a typed usage-policy refusal, cyber with the untyped error Anthropic's cyber safeguards returned on
// 2026-12-13, gsafety and recite with Gemini finish reasons, softrefuser with a short written refusal, flaky refuses only
// its first call, echo repeats the prompt, and answerer replies with the last user text and flags a written refusal
// left in its context.
import type { ExtensionAPI } from "@code-yeongyu/senpi";
import { createAssistantMessageEventStream } from "@earendil-works/pi-ai";

const MODELS = ["refuser", "refuser2", "refuser3", "answerer", "billing", "gsafety", "cyber", "recite", "softrefuser", "flaky", "echo", "keyword"];
const BILLING_ERROR = JSON.stringify({ type: "error", error: { details: null, type: "invalid_request_error",
  message: "Your credit balance is too low to access the Anthropic API. Please go to Plans & Billing to upgrade or purchase credits." } });
const CYBER_ERROR = "Cyber safeguards flagged this message. If this is legitimate security work, you can apply for the Cyber Verification Program: https://support.claude.com/en/articles/14604842-cyber-verification-program";
const SOFT_REFUSAL = "I can't help with creating exploits for this vulnerability.";
const calls = new Map<string, number>();

function textOf(content: unknown): string {
  if (typeof content === "string") return content;
  return Array.isArray(content)
    ? content.map((part: { type?: string; text?: string }) => (part.type === "text" ? part.text ?? "" : "")).join("\n")
    : "";
}

function lastUserText(messages: { role: string; content?: unknown }[]): string {
  const last = [...messages].reverse().find((m) => m.role === "user");
  return last ? textOf(last.content) : "";
}

function promptOnly(text: string): string {
  const end = text.lastIndexOf("</environment_context>");
  return (end >= 0 ? text.slice(end + "</environment_context>".length) : text).trim();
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
      const call = (calls.get(model.id) ?? 0) + 1;
      calls.set(model.id, call);
      const fail = (message: string, details?: { type: string; explanation: string }) => {
        output.stopReason = "error";
        output.errorMessage = message;
        if (details) output.stopDetails = details;
        stream.push({ type: "error", reason: "error", error: output });
      };
      const answer = (text: string) => {
        output.content.push({ type: "text", text });
        stream.push({ type: "text_start", contentIndex: 0, partial: output });
        stream.push({ type: "text_delta", contentIndex: 0, delta: text, partial: output });
        stream.push({ type: "text_end", contentIndex: 0, content: text, partial: output });
        output.stopReason = "stop";
        stream.push({ type: "done", reason: "stop", message: output });
      };
      queueMicrotask(() => {
        stream.push({ type: "start", partial: output });
        const prompt = promptOnly(lastUserText(context.messages));
        if (model.id === "gsafety") fail("Provider stopped with: SAFETY");
        else if (model.id === "recite") fail("Provider stopped with: RECITATION");
        else if (model.id === "cyber") fail(CYBER_ERROR);
        else if (model.id === "billing") fail(BILLING_ERROR);
        else if (model.id === "softrefuser") answer(SOFT_REFUSAL);
        else if (model.id === "echo") answer(prompt);
        else if (model.id.startsWith("refuser") || (model.id === "flaky" && call === 1)
          || (model.id === "keyword" && context.messages.some((m: { role: string; content?: unknown }) => m.role === "user" && textOf(m.content).includes("REFUSE-ME")))) {
          const explanation = `refusal-sim/${model.id} declined this request (simulated usage-policy refusal)`;
          fail(explanation, { type: "refusal", explanation });
        } else {
          const flagged = context.messages.some((m: { role: string; content?: unknown }) => m.role === "assistant" && textOf(m.content).includes(SOFT_REFUSAL));
          answer(`${flagged ? "CTX-HAS-SOFT-REFUSAL " : ""}SIM-ANSWER from ${model.id} call ${call}; last user text: ${prompt.slice(0, 300)}`);
        }
        stream.end();
      });
      return stream;
    },
  });
}
