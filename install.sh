#!/usr/bin/env bash
# pdf-to-markdown-skill installer
# Creates a Python venv and installs marker-pdf so the skill's resolve_marker
# lookup chain finds it.
#
# Override location: MARKER_ENV=/path/to/venv ./install.sh

set -euo pipefail

MARKER_ENV="${MARKER_ENV:-$HOME/marker-env}"
PYTHON="${PYTHON:-python3}"

log() { printf '[pdf-to-markdown-skill] %s\n' "$*"; }
die() { printf '[pdf-to-markdown-skill] ERROR: %s\n' "$*" >&2; exit 1; }

# 1. Python
if ! command -v "$PYTHON" >/dev/null 2>&1; then
  die "'$PYTHON' not found. Install Python 3.10+ first (brew install python@3.12 or pyenv)."
fi

PY_VER="$("$PYTHON" -c 'import sys; print("%d.%d" % sys.version_info[:2])')"
log "using $PYTHON ($PY_VER)"

# Require >= 3.10
PY_MAJOR="${PY_VER%%.*}"
PY_MINOR="${PY_VER##*.}"
if [[ "$PY_MAJOR" -lt 3 ]] || { [[ "$PY_MAJOR" -eq 3 ]] && [[ "$PY_MINOR" -lt 10 ]]; }; then
  die "marker-pdf requires Python 3.10+. Current: $PY_VER"
fi

# 2. Create venv
if [[ -d "$MARKER_ENV" ]]; then
  log "venv already exists at $MARKER_ENV (reusing)"
else
  log "creating venv at $MARKER_ENV"
  "$PYTHON" -m venv "$MARKER_ENV"
fi

# 3. Install marker-pdf
log "upgrading pip"
"$MARKER_ENV/bin/pip" install --upgrade pip >/dev/null

log "installing marker-pdf (this can take several minutes — downloads torch, transformers, etc.)"
"$MARKER_ENV/bin/pip" install --upgrade marker-pdf

# 4. Verify
if [[ ! -x "$MARKER_ENV/bin/marker_single" ]]; then
  die "install finished but marker_single not found at $MARKER_ENV/bin/marker_single"
fi

VERSION="$("$MARKER_ENV/bin/pip" show marker-pdf | awk '/^Version:/ {print $2}')"
log "marker-pdf $VERSION installed"
log "marker_single → $MARKER_ENV/bin/marker_single"

cat <<EOF

Done.

To use directly:
  $MARKER_ENV/bin/marker_single "<file.pdf>" --output_dir ~/Desktop/output

To let the agent skill find it automatically, either:
  (a) Rely on the default: the skill checks \$HOME/marker-env/bin/marker_single, or
  (b) Export in your shell rc:
        export MARKER_ENV="$MARKER_ENV"

If you haven't yet copied SKILL.md into your skills directory:
  mkdir -p ~/.claude-personal/skills/pdf-to-markdown
  curl -sSL https://raw.githubusercontent.com/jay-seol_karrot/pdf-to-markdown-skill/main/SKILL.md \\
    > ~/.claude-personal/skills/pdf-to-markdown/SKILL.md

EOF
