---
name: pdf-to-markdown
description: Convert PDFs to high-fidelity Markdown using datalab-to/marker. Use when a user asks to convert one or more PDF files to .md, especially books, 매뉴얼, 가이드북, 보고서, 판례, 논문 where table/image/layout fidelity matters. Preserves page images, tables, equations under `<output_dir>/<basename>/<basename>.md` alongside `_meta.json` and `_page_X_Picture_N.jpeg`. Route HWP/HWPX files to the `hwp` skill instead; use `markitdown` for docx/pptx/xlsx/html/image/audio.
license: MIT
metadata:
  category: documents
  locale: ko-KR,en
  engine: marker-pdf
  phase: v1
  upstream: https://github.com/datalab-to/marker
---

# pdf-to-markdown

## What this skill does

[datalab-to/marker](https://github.com/datalab-to/marker) (34k⭐) 기반 고정밀 PDF→Markdown 변환.
표/수식/레이아웃/이미지 복원 품질이 `markitdown`·`kordoc` 보다 일관되게 좋다.

출력 구조:
```
<output_dir>/<pdf-basename>/
  <pdf-basename>.md
  <pdf-basename>_meta.json
  _page_0_Picture_0.jpeg
  _page_0_Figure_0.jpeg
  ...
```

## When to use

- "이 PDF md로 바꿔줘" / "PDF들 전부 md로 변환해줘"
- 책/매뉴얼/가이드북/판례집처럼 **표·그림·본문 구조가 중요한** PDF
- 스캔본에 가까운 PDF (marker는 OCR + 레이아웃 모델 사용)
- 출력물을 `<output_dir>/<name>/` 폴더 구조로 받고 싶을 때

## When NOT to use

- `.hwp` / `.hwpx` / `.hwpml` → `hwp` 스킬 (kordoc) 로 라우팅
- `.docx` / `.pptx` / `.xlsx` / `.html` / 이미지 단일 / 오디오 → `markitdown`
- 빠른 1회성 변환이면 → `kordoc <file>.pdf -o <file>.md` 가 더 빠름 (marker는 PDF당 수 분)

## Prerequisites

- Python 3.10+
- `marker-pdf` 패키지가 venv에 설치돼 있고 CLI(`marker_single`, `marker`)가 PATH 또는 고정 venv 안에 있어야 함
- 이 저장소의 `install.sh` 를 한 번 실행하면 `~/marker-env` 에 venv 생성 + `marker-pdf` 설치까지 자동 처리

## Resolving the marker binary

에이전트는 다음 순서로 `marker_single` 경로를 결정한다:

1. 환경변수 `MARKER_BIN` 이 있으면 그 값 사용
2. 환경변수 `MARKER_ENV` 가 있으면 `$MARKER_ENV/bin/marker_single`
3. `$HOME/marker-env/bin/marker_single` 존재하면 사용
4. `command -v marker_single` PATH 탐색
5. 어느 것도 없으면 **변환 중단** 후 사용자에게 `install.sh` 실행 안내

Bash 스니펫 (내부에서 사용):

```bash
resolve_marker() {
  if [[ -n "${MARKER_BIN:-}" && -x "$MARKER_BIN" ]]; then echo "$MARKER_BIN"; return; fi
  if [[ -n "${MARKER_ENV:-}" && -x "$MARKER_ENV/bin/marker_single" ]]; then echo "$MARKER_ENV/bin/marker_single"; return; fi
  if [[ -x "$HOME/marker-env/bin/marker_single" ]]; then echo "$HOME/marker-env/bin/marker_single"; return; fi
  if command -v marker_single >/dev/null 2>&1; then command -v marker_single; return; fi
  echo ""
}
```

## Default invocation

단일 PDF:

```bash
MARKER="$(resolve_marker)"
[[ -z "$MARKER" ]] && { echo "marker not installed. Run install.sh from pdf-to-markdown-skill repo."; exit 1; }
OUT="${OUTPUT_DIR:-$HOME/Desktop/output}"
mkdir -p "$OUT"
"$MARKER" "<PDF 경로>" --output_dir "$OUT"
```

여러 개 sequential (marker는 GPU/CPU 모델을 쓰므로 **병렬화하지 말 것**):

```bash
for PDF in "/path/a.pdf" "/path/b.pdf" "/path/c.pdf"; do
  echo "=== $(basename "$PDF") ==="
  "$MARKER" "$PDF" --output_dir "$OUT" 2>&1 | tail -3
done
```

폴더 통째 배치 (venv 안의 `marker` 커맨드):

```bash
MARKER_BATCH="$(dirname "$MARKER")/marker"
"$MARKER_BATCH" "<입력 폴더>" --output_dir "$OUT"
```

## Routing policy

| 확장자 | 라우팅 |
|---|---|
| `.pdf` | **이 스킬 (marker)** |
| `.hwp`, `.hwpx`, `.hwpml` | `hwp` 스킬 (`kordoc`) |
| `.docx`, `.pptx`, `.xlsx`, `.html`, `.htm` | `markitdown` |
| 이미지 단독 (`.png`/`.jpg`) | `markitdown` |
| `.md`, `.txt` | 변환 불필요 |

사용자가 "빠르게", "가볍게" 같은 단어를 쓰면 marker 대신 `kordoc <pdf> -o <md>` 제안.

## Execution protocol

1. `resolve_marker` 로 바이너리 확보. 없으면 `install.sh` 안내.
2. 입력 파일 존재·크기 확인 (`ls -la`).
3. `<output_dir>` 없으면 `mkdir -p`.
4. 여러 파일이면 **백그라운드 단일 태스크**로 sequential 루프 (동시 실행 금지).
5. 완료 후 `<output_dir>/<basename>/<basename>.md` 생성 확인 + 크기·줄수 보고.
6. `UnknownErrorException: cMapUrl` / `CCITTFax fallback` 같은 경고는 비치명적.

## Output reporting template

```
| 원본 PDF | → md | 크기 | 줄수 |
|---|---|---:|---:|
| <basename>.pdf | <output_dir>/<basename>/<basename>.md | <size> | <lines> |
```

## Known issues

- marker는 PDF당 **수 분** 걸린다 (100페이지 기준 3~7분). 3개 배치면 10~20분. 항상 `run_in_background`.
- 구형 정부 문서는 `pdfjs-dist` 경고가 뜰 수 있음 — 본문은 정상.
- 출력 경로에 같은 basename 폴더가 있으면 **덮어쓴다**.

## Related skills

- `hwp` — HWP/HWPX 문서는 kordoc
- `rhwp-edit` — HWP 바이너리 편집
- `markitdown` (Python CLI) — Office/HTML/이미지 등
- `kordoc` (npm CLI) — HWP/PDF/DOCX/XLSX 통합 가벼운 변환

## License

MIT — see LICENSE

Upstream engine: [datalab-to/marker](https://github.com/datalab-to/marker) (GPL-3.0)
