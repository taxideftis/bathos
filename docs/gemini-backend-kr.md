# Gemini 백엔드 (로컬 번역 프록시 경유) — BATHOS

> 갱신: 2026-12-18 · 대독: Paul(리드) · 판정 근거: 웹 검색(공식 문서 미확인 항목은 명시)

## 1. 한 줄 요약

Gemini는 **공식 Anthropic 호환 엔드포인트가 없다**(2026-12-18 검증 — GLM/Kimi/DeepSeek/Qwen은
각자 공식 엔드포인트를 제공). 따라서 Claude Code가 말하는 Anthropic 형식(`/v1/messages`)을
Gemini API 형식으로 **번역하는 로컬 프록시**(LiteLLM proxy)를 경유해서만 연결된다.
BATHOS는 프록시 포트를 **4010**으로 고정하는 관례를 쓰며, 이 포트가 `bathos model detect`의
탐지 키다(127.0.0.1:4010 / localhost:4010 / 0.0.0.0:4010 → `gemini` 백엔드).

## 2. 셋업 (3단계)

```bash
# (1) 키 등록 — Gemini API 키 (aistudio.google.com 에서 발급)
bathos key set gemini --file <키파일>     # 또는 stdin: echo <키> | bathos key set gemini
source ~/.bathos/gemini.env               # → BATHOS_GEMINI_KEY 주입

# (2) 번역 프록시 기동 (별도 터미널)
pip install 'litellm[proxy]'
GEMINI_API_KEY=$BATHOS_GEMINI_KEY litellm --model gemini/gemini-3-pro-preview --port 4010

# (3) 셸 env 주입
source scripts/gemini-env.sh              # ANTHROPIC_BASE_URL=http://127.0.0.1:4010
claude                                     # 이 세션은 Gemini로 호출된다
```

복귀: `scripts/gemini-env.sh --unset` 후 `claude` 재기동 (또는 `bathos model switch claude --apply`).

## 3. 사용 규칙 (엔진이 강제)

- **env-global 런타임이다** — GLM/Kimi/DeepSeek/Qwen과 동일한 혼합 배치 규칙이 적용된다.
  한 Claude Code 세션에서 gemini와 claude/codex 이외의 env-global 백엔드를 **동시에** 쓸 수
  없다(프로세스 전역 `ANTHROPIC_BASE_URL`). `bathos model validate --wave W5`가 검사한다.
- **탐지는 관례 기반이다** — Google 호스트가 아니라 *프록시 포트 4010*으로 분류한다. 다른
  포트로 프록시를 띄우면 `bathos model detect`가 claude로 언더탐지한다(관대한 폴백 — 오류
  아님). 4010을 다른 용도로 점유하지 말 것.
- **모델 핀은 [미확인 V-8]** — `ANTHROPIC_MODEL` 경유 동작은 프록시에 따라 다르다. LiteLLM은
  `gemini/<model>` 프리픽스를 요구한다(예: `gemini/gemini-3-pro-preview`).
- 키 등록 대상: `bathos key set|list|rm|scan gemini` (변수명 `BATHOS_GEMINI_KEY`).

## 4. 검증 상태 (정직 표기)

| 항목 | 상태 |
|------|------|
| 공식 Anthropic 호환 엔드포인트 부재 | ✅ 웹 검색 3회 교차 확인(2026-12-18) — 3차 자료·번역 프록시 사례만 존재 |
| LiteLLM 프록시 경로 | ✅ 공식 문서(docs.litellm.ai/docs/providers/gemini) 존재 |
| 모델 ID (gemini-3-pro-preview 등) | ⚠️ verified=false — 사용 전 aistudio.google.com/docs/models 재확인 |
| 이 저장소에서의 라이브 연결 | ❌ 미검증 — GLM(2026-07-16 live PASS)과 달리 실측 기록 없음 |
