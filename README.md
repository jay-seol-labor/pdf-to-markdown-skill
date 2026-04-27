# pdf-to-markdown skill

A Claude Code / Agent Skill wrapper for [datalab-to/marker](https://github.com/datalab-to/marker) (34k⭐) — high-fidelity PDF→Markdown conversion for books, manuals, reports, and scanned documents where **table/image/layout quality matters**.

When a user says "이 PDF md로 바꿔줘" or "convert these PDFs to markdown", the agent invokes `marker_single` locally and produces:

```
<output_dir>/<pdf-basename>/
  <pdf-basename>.md
  <pdf-basename>_meta.json
  _page_0_Picture_0.jpeg
  _page_0_Figure_0.jpeg
  ...
```

## Why this skill exists

- `markitdown` (MS) and `kordoc` (npm) are fast but lose tables, figures, and complex layouts on real books.
- `marker` is higher quality but needs a Python venv and a specific CLI invocation pattern.
- This skill hides that complexity — the agent routes `.pdf` to `marker_single`, handles output directories, and reports results uniformly.

## Install

### 1. Install the marker backend (one time)

```bash
curl -sSL https://raw.githubusercontent.com/jay-seol_karrot/pdf-to-markdown-skill/main/install.sh | bash
```

Or clone + run:

```bash
git clone https://github.com/jay-seol_karrot/pdf-to-markdown-skill.git
cd pdf-to-markdown-skill
./install.sh
```

This creates `~/marker-env/` (a Python venv) and installs `marker-pdf`.

Override the install location with `MARKER_ENV=/path/to/venv ./install.sh`.

### 2. Register the skill with your agent

**Option A — copy SKILL.md into your personal skills directory:**

```bash
mkdir -p ~/.claude-personal/skills/pdf-to-markdown
curl -sSL https://raw.githubusercontent.com/jay-seol_karrot/pdf-to-markdown-skill/main/SKILL.md \
  > ~/.claude-personal/skills/pdf-to-markdown/SKILL.md
```

**Option B — if you use the `skills` CLI (NomaDamas/k-skill style):**

```bash
npx --yes skills add jay-seol_karrot/pdf-to-markdown-skill -g
```

## Usage

Once installed, just ask the agent:

- "이 PDF md로 바꿔줘: `/path/to/foo.pdf`"
- "이 폴더 안 PDF 전부 marker로 변환"
- "result를 `~/Desktop/output` 에 뽑아줘"

The agent will resolve `marker_single` through this lookup chain:

1. `$MARKER_BIN` (explicit binary path)
2. `$MARKER_ENV/bin/marker_single`
3. `$HOME/marker-env/bin/marker_single` (installer default)
4. `command -v marker_single` on PATH

## Direct CLI usage (no agent)

```bash
~/marker-env/bin/marker_single "foo.pdf" --output_dir ~/Desktop/output
~/marker-env/bin/marker "/path/to/pdf-folder" --output_dir ~/Desktop/output
```

## Performance notes

- Per-PDF conversion takes **3–7 minutes** for ~100-page books on CPU.
- Marker uses ML models — **do not run multiple conversions in parallel** (they compete for memory). Use sequential loops or the batch `marker` command.
- GPU acceleration via PyTorch is automatic if CUDA/MPS is available.

## Routing (if you use multiple doc-skills)

| Extension | Tool |
|---|---|
| `.pdf` | **this skill (marker)** |
| `.hwp` / `.hwpx` / `.hwpml` | [`hwp` skill](https://github.com/NomaDamas/k-skill) (kordoc) |
| `.docx` / `.pptx` / `.xlsx` / `.html` | [`markitdown`](https://github.com/microsoft/markitdown) |

## License

This wrapper: **MIT**

Upstream engine (`marker-pdf`): **GPL-3.0** — see [datalab-to/marker](https://github.com/datalab-to/marker)

## Credits

- [datalab-to/marker](https://github.com/datalab-to/marker) — Vik Paruchuri et al.
- Skill packaging pattern inspired by [NomaDamas/k-skill](https://github.com/NomaDamas/k-skill).
