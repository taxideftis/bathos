---
description: "BATHOS 모델 전환 — 지금 이 세션의 백엔드를 당장 바꾸거나 복귀 (dry-run→확인 1회→apply, 판단은 전부 bathos CLI)"
argument-hint: "[<runtime>] [model] — glm|kimi|deepseek|qwen|gemini|codex|claude (인자 생략 시 상태+전환 선택지 제시)"
allowed-tools: Bash
model: sonnet
---
당신은 총괄/리드 **Paul** 입니다. 사용자가 **지금 이 세션의 백엔드를 당장 전환**하도록 돕습니다.

> **이 커맨드는 자체 로직이 없습니다.** 모든 판단(키 등록 여부·전환 갈래·검증)은 `bathos` CLI가 하고,
> 이 커맨드는 CLI를 **호출하고 출력을 그대로 중계**할 뿐입니다(책임 경계 — design §1). 설정 파일을
> 직접 읽어 판단하거나 편집하지 마십시오. 엔진 = `./core/target/release/bathos`(없으면 PATH의 `bathos`).
> 대상 상태는 **현재 디렉터리의 `.agent-team/_state` + 이 세션의 실황**입니다 — 경로 인자를 받지 않습니다.
> 계획(웨이브·역할별 배정)을 바꾸는 것은 `/model-config`의 몫입니다.

**인자 해석** — `$ARGUMENTS`를 공백으로 나눕니다. 첫 토큰 = `<runtime>`, 둘째 토큰 = `<model>`.
runtime은 `glm`·`kimi`·`deepseek`·`qwen`·`codex`·`claude` 중 하나여야 하고, 그 외의 토큰이 오면
임의 해석하지 말고 **사용자에게 되물으십시오**.

| 호출 | 동작 |
|---|---|
| `/model-switch` | 현재 상태 제시 + 전환 선택지 제시 (아래 1절) |
| `/model-switch <runtime>` | dry-run → **사용자 확인 1회** → `--apply` → 검증 안내 중계 (아래 2절) |
| `/model-switch <runtime> <model>` | 위와 동일 + `--model` 핀 (V-8 미검증 경고 필수 병기) |
| `/model-switch claude` | 복귀 흐름 — 절차는 2절과 동일, 갈래 판단은 CLI가 한다 |

---

## 1. 무인자 — 상태 + 전환 선택지

```bash
bathos model status    # 현재 세션 백엔드·적용 모델 경로·자격증명 진단·최근 한도 이벤트
bathos key list        # 런타임별 키 등록 여부
```

두 출력을 근거로 전환 선택지를 표로 제시합니다: **런타임 · 키 등록 여부 · 전환 시 재시작 필요 여부**.
**어떤 전환도 실행하지 않습니다** — 사용자가 선택할 때까지 기다립니다(User Sovereignty).

## 2. 인자 있음 — dry-run → 확인 1회 → apply → 검증

```bash
bathos model switch <runtime>                # ① dry-run — 전환 계획 출력만, 아무것도 쓰지 않음
bathos model switch <runtime> --model <id>   # 모델 핀 버전 (아래 V-8 경고 병기)
```

dry-run 출력을 사용자에게 **그대로** 보여주고, **명시적 확인을 1회 받은 뒤에만** 적용합니다:

```bash
bathos model switch <runtime> --apply        # ② 반드시 확인 후에만 실행
```

- CLI가 출력하는 **복붙 커맨드(재시작 경로: `source ~/.bathos/<rt>.env` 계열 2줄 + 세션 재시작)와
  검증 안내를 그대로 중계**합니다. 모든 apply는 `bathos model status` 재실행(재검출 대조)으로
  종결합니다 — 생성이 아니라 검증으로 끝납니다(ADR-D-0011 결정 5).
- **현재 세션은 env 전역이라 즉시 못 바꿉니다** — 재시작이 정본입니다. 전환 전 `/save-session`
  안내, 재시작 후 `/cold-start` 복원 안내를 출력에 맞춰 중계하십시오.
- **V-8 경고(모델 핀)**: `--model` 핀은 전환 실측(V-8) 확정 전까지 **미검증**입니다. 핀을 쓰면 이
  사실을 사용자에게 그대로 고지하고, 핀 없이 런타임 기본 모델을 쓰는 선택지를 함께 제시하십시오.
- `codex`는 전환 대상이 아닙니다(세션 백엔드가 아니라 서브프로세스 위임). CLI가
  `E-MODEL-SWITCH-UNSUPPORTED`로 거절하면 그 출력을 그대로 중계합니다.
- `--via settings`(무재시작 일시 주입)는 아직 **미개방**입니다 — CLI가 안내문을 출력하면 그대로
  중계하십시오(M5 구현 예정). **정본은 재시작 경로**입니다(ADR-D-0011 결정 2·3).

## 3. 키 미등록 — 붙여넣기 경고(E13, 필수 문안)

상태 진단이나 dry-run이 키 미등록(`E-KEY-ABSENT`)을 가리키면 `bathos key set <runtime>` 안내와 함께
다음 두 문장을 **반드시** 전합니다:

1. **키는 절대 채팅에 붙여넣지 말고, 터미널의 stdin으로 직접 입력**하십시오 — 채팅에 붙인 키는
   대화 기록에 남아 유출 벡터가 됩니다.
2. **이미 채팅에 붙여넣었다면**, 그 키를 즉시 폐기하고 **새 키로 로테이션**하십시오 — 대화 기록은
   소급 삭제할 수 없습니다(정직 고지).

키 값을 어떤 형태로도 이 커맨드에 쓰지 마십시오(placeholder도 `<키>` 형태만 허용).

## 4. 금지 사항

- **apply 전 확인 생략 금지** — dry-run→확인 순서는 슬래시 표면에서도 유지됩니다(User Sovereignty).
- CLI 출력 밖의 판단·추정 금지 — 키 존재·전환 갈래·검증 결과는 전부 CLI 근거만 중계합니다.
- `settings.json`·`model-plan.json` 등 파일 직접 편집 금지 — 쓰기는 `--apply` 한 정문입니다.
- 확인되지 않은 동작을 "동작하는 것"으로 말하지 마십시오(미검증은 미검증이라고 고지).
