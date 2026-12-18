#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# BATHOS  scripts/gemini-env.sh  —  run Claude Code/BATHOS on Google Gemini
#                                      via a local translation proxy (port 4010)
#
# Fact (verified 2026-12-18): the Gemini API has no official Anthropic-compatible
# endpoint. Unlike GLM/Kimi/DeepSeek/Qwen, a URL swap alone cannot reach it.
# A local proxy (LiteLLM) translates Anthropic /v1/messages into Gemini calls.
#
# Usage:  BATHOS_GEMINI_KEY=<key> source scripts/gemini-env.sh
#        (must be `source`d — the exports have to land in the current shell. Merely running it does nothing.)
# Proxy:  one-time setup — `pip install 'litellm[proxy]'`, then in a separate terminal:
#           GEMINI_API_KEY=$BATHOS_GEMINI_KEY litellm --model gemini/gemini-3-pro-preview --port 4010
#         The helper only checks the proxy and prints the start command when it is down.
#         It never spawns a background process on its own.
# Revert:  scripts/gemini-env.sh --unset  (or just open a new shell)
#
# Hard rule: never hardcode the key in this file (guards against committing it by accident).
# Inject it via BATHOS_GEMINI_KEY (`bathos key set gemini` can register it in ~/.bathos/gemini.env).
# Reference: docs/gemini-backend-kr.md
# ---------------------------------------------------------------------------

# BATHOS-convention proxy port. detect_from_base_url classifies 127.0.0.1:4010 as gemini.
BATHOS_GEMINI_PROXY_PORT="${BATHOS_GEMINI_PROXY_PORT:-4010}"

# --unset: drop the Gemini proxy settings and fall back to Claude (Anthropic)
if [ "${1:-}" = "--unset" ]; then
  unset ANTHROPIC_BASE_URL ANTHROPIC_AUTH_TOKEN API_TIMEOUT_MS GEMINI_API_KEY
  echo "[gemini-env] 해제됨 — Claude(Anthropic) 기본 백엔드로 복귀."
  return 0 2>/dev/null || exit 0
fi

# Detect whether we were sourced (without it the exports are meaningless)
_sourced=0
if [ -n "${BASH_SOURCE:-}" ] && [ "${BASH_SOURCE[0]}" != "$0" ]; then _sourced=1; fi
if [ -n "${ZSH_EVAL_CONTEXT:-}" ] && case "$ZSH_EVAL_CONTEXT" in *:file) true;; *) false;; esac; then _sourced=1; fi

if [ -z "${BATHOS_GEMINI_KEY:-}" ]; then
  echo "[gemini-env] ✗ BATHOS_GEMINI_KEY 미설정. 사용법: BATHOS_GEMINI_KEY=<키> source scripts/gemini-env.sh" >&2
  echo "             (bathos key set gemini --file <파일> 로 등록한 뒤 'source ~/.bathos/gemini.env' 를 먼저 할 수도 있다.)" >&2
  [ "$_sourced" = "1" ] && return 1 2>/dev/null; exit 1
fi

# Check the proxy. Print the start command when it is down. Never spawn it ourselves.
_proxy_up=0
if command -v curl >/dev/null 2>&1; then
  if curl -s -o /dev/null -m 2 "http://127.0.0.1:${BATHOS_GEMINI_PROXY_PORT}/health/liveliness" 2>/dev/null; then
    _proxy_up=1
  fi
fi
if [ "$_proxy_up" != "1" ]; then
  echo "[gemini-env] ⚠ 프록시(포트 ${BATHOS_GEMINI_PROXY_PORT})가 응답하지 않습니다." >&2
  echo "  먼저 별도 터미널에서: GEMINI_API_KEY=\$BATHOS_GEMINI_KEY litellm --model gemini/gemini-3-pro-preview --port ${BATHOS_GEMINI_PROXY_PORT}" >&2
  echo "  (pip install 'litellm[proxy]' 필요 — docs/gemini-backend-kr.md §2 참고)" >&2
fi

export ANTHROPIC_BASE_URL="http://127.0.0.1:${BATHOS_GEMINI_PROXY_PORT}"
export ANTHROPIC_AUTH_TOKEN="$BATHOS_GEMINI_KEY"
export API_TIMEOUT_MS="${API_TIMEOUT_MS:-3000000}"

echo "[gemini-env] ✓ Gemini 백엔드 설정 완료 (로컬 번역 프록시 경유)"
echo "          ANTHROPIC_BASE_URL=$ANTHROPIC_BASE_URL"
echo "          ANTHROPIC_AUTH_TOKEN=***(BATHOS_GEMINI_KEY)"
echo "          → 이제 'claude' 실행 시 Gemini로 호출됩니다. 팀원 모델은 /config 기본값 권장(docs/gemini-backend-kr.md §3)."

if [ "$_sourced" != "1" ]; then
  echo "[gemini-env] ⚠ 이 스크립트는 실행이 아니라 'source' 해야 현재 셸에 적용됩니다." >&2
fi
