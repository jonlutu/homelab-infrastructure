# LLM serving: llama.cpp, llama-swap, Ollama

## Components

| Piece | Role |
|---|---|
| **llama.cpp `llama-server`** | Runs one GGUF model, OpenAI-compatible HTTP API, continuous batching, multiple slots |
| **llama-swap** | A small proxy that starts/stops `llama-server` processes on demand based on the `model` field of the request; one stable URL for all models |
| **Ollama** (optional) | Convenient model manager/runtime; good for quick experiments and tools that expect its API |
| **Gateway policy layer** (optional) | Your own thin proxy for per-client limits, "busy" answers (HTTP 409) instead of evicting a busy model, logging |

## llama-server essentials

```bash
llama-server \
  --host 127.0.0.1 --port ${PORT} \
  -m /srv/models/<model>.gguf \
  -c 131072        \   # TOTAL context, shared by all slots
  -np 4            \   # parallel slots  → context per slot = c / np
  -ngl 99          \   # offload all layers to the GPU/iGPU
  --jinja              # use the model's chat template (needed for tool calling)
```

Notes:

- **Context per slot = `-c` ÷ `-np`.** `-c 524288 -np 4` gives 128K per slot. Size it to your real workload; KV cache memory is the bill.
- **KV cache quantisation** (`--cache-type-k q8_0 --cache-type-v q8_0`) roughly halves KV memory with small quality loss; test on your tasks.
- **Flash attention** is usually worthwhile; the flag syntax changed between releases, so check `llama-server --help` for your build.
- **Speculative decoding / multi-token prediction** (draft model or built-in heads) can raise tokens/s on code-like text and lower it on free prose.
  Measure on *your* prompts before adopting.
- Pin the llama.cpp **release tag** (`bNNNN`) and record it in the version manifest. Upgrade on a copy, run a fixed prompt set, compare.

## llama-swap

`configs/llama-swap.example.yaml` shows a complete file. Key ideas:

- `models:` maps a public name (and aliases) to the exact command line. `${PORT}` is injected.
- `ttl:` unloads an idle model after N seconds; omit it for the model that must always stay resident.
- `groups:` can keep a small embedding/fast model resident next to a big one so both answer without swapping.
- Start it as a user service bound to loopback: `llama-swap --config ~/.config/llama-swap/config.yaml --listen 127.0.0.1:8080`.
- Inspect state: `curl -s http://127.0.0.1:8080/running`.
- **Do not edit the config while a request is running**; check `/running` first.

## Ollama alongside

- Bind it to loopback (`OLLAMA_HOST=127.0.0.1:11434`) and set `OLLAMA_KEEP_ALIVE` deliberately; it competes for the same memory as llama-swap.
- Use it for models you only try occasionally; keep production aliases in llama-swap so there is one policy.

## Gateway pattern

Apps call one URL:

```
POST http://127.0.0.1:8080/v1/chat/completions   {"model": "fast", "messages": [...]}
```

Why: model swaps, context changes and backends can change without touching any app. If you add a policy layer,
make it answer **"busy"** rather than evicting a model another client is using, and let callers fall back to another alias.

## Evaluating models (keep it boring)

1. Fix a prompt/task set (quiz, code tasks with hidden tests, tool-calling cases, long-context recall).
2. Run each candidate on the same hardware/config; record time, tokens/s, pass rate.
3. Change **one variable at a time** (model, quant, context, draft model).
4. Treat vendor claims as hypotheses; keep the table of results next to the config that produced them.

## Health checks

- `curl -s http://127.0.0.1:8080/v1/models` returns the alias list.
- A tiny completion (`max_tokens: 1`) proves the model path end to end; schedule it, don't run it on every request.
