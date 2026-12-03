#!/usr/bin/env bash
set -u
ok(){ printf "  OK   %s\n" "$1"; }
no(){ printf "  FAIL %s\n" "$1"; FAILED=1; }
FAILED=0
[ -f .env ] && { set -a; . ./.env; set +a; }

echo "== Toolchain =="
uv run python -c "print(1)" >/dev/null 2>&1 && ok "uv + python" || no "uv + python"
command -v jq >/dev/null && ok "jq" || no "jq"
docker run --rm hello-world >/dev/null 2>&1 && ok "docker" || no "docker"

echo "== Ollama =="
curl -sf http://localhost:11434/api/tags >/dev/null && ok "ollama daemon" || no "ollama daemon"
curl -s http://localhost:11434/api/chat -d '{"model":"qwen3:8b","stream":false,
 "messages":[{"role":"user","content":"Thoi tiet Ha Noi?"}],
 "tools":[{"type":"function","function":{"name":"get_weather","description":"weather",
 "parameters":{"type":"object","properties":{"city":{"type":"string"}},"required":["city"]}}}]}' \
 | jq -e '.message.tool_calls[0].function.name' >/dev/null 2>&1 \
 && ok "ollama tool calling" || no "ollama tool calling"

echo "== API keys =="
curl -s "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent" \
 -H "x-goog-api-key: ${GEMINI_API_KEY:-}" -H 'Content-Type: application/json' \
 -d '{"contents":[{"parts":[{"text":"say ok"}]}]}' \
 | jq -e '.candidates[0].content.parts[0].text' >/dev/null 2>&1 && ok "gemini" || no "gemini"

curl -s https://api.groq.com/openai/v1/chat/completions \
 -H "Authorization: Bearer ${GROQ_API_KEY:-}" -H "Content-Type: application/json" \
 -d '{"model":"openai/gpt-oss-20b","messages":[{"role":"user","content":"say ok"}]}' \
 | jq -e '.choices[0].message.content' >/dev/null 2>&1 && ok "groq" || no "groq"

curl -s https://openrouter.ai/api/v1/models -H "Authorization: Bearer ${OPENROUTER_API_KEY:-}" \
 | jq -e '.data[0].id' >/dev/null 2>&1 && ok "openrouter" || no "openrouter"

echo "== Repo =="
git check-ignore -q .env && ok ".env is ignored" || no ".env NOT ignored"
git ls-files --error-unmatch .env >/dev/null 2>&1 && no ".env IS TRACKED - xoa ngay" || ok ".env not tracked"

echo
[ "$FAILED" -eq 0 ] && echo "NGAY 0 XONG." || echo "Con mon chua pass o tren."
