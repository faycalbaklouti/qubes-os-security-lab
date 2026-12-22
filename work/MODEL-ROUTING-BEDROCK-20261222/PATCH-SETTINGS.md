Use Bedrock last for availability retries on the two approved writer models. The six arrays in [settings-patch.json](staged/settings-patch.json) preserve the order of the existing routes.

Merge only those six keys into `retry.fallbackChains` in each settings file. Replace each matching array, not the whole object. This makes a second merge a no-op. Leave other models and retry options alone.

Each direct, gateway and bare key appends this model once:

```
ai-gateway-bedrock/bedrock/global.anthropic.claude-opus-5-5
```

Keep all six arrays within the same model family. Don't add a thinking suffix here. The runner uses `:max` in its separate refusal chain. Only lanes marked `prose-writer` can use the existing GPT alternatives.

Check that each original array matches the staged array without its last element before merging. If it differs, reconcile the order first. The settings diff compares just these keys, not a complete settings file.

Written with AI assistance: GPT 6.3 Astra compared the six arrays with the runner's settings and wrote these instructions without manual review.
