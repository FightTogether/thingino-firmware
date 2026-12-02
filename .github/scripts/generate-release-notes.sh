#!/usr/bin/env bash
# Render a structured release body from .github/release-notes-template.md.
# Called by the finalize-release job of firmware-stable.yml.
set -euo pipefail

TAG=""
VERSION=""
HASH=""
REPO=""
OUT="release_notes.md"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --tag)     TAG="$2";     shift 2 ;;
        --version) VERSION="$2"; shift 2 ;;
        --hash)    HASH="$2";    shift 2 ;;
        --repo)    REPO="$2";    shift 2 ;;
        --out)     OUT="$2";     shift 2 ;;
        *) echo "unknown argument: $1" >&2; exit 1 ;;
    esac
done

# Backward-compatible fallback for callers that only pass a tag.
if [[ -z "$VERSION" ]]; then
    VERSION="$TAG"
fi

DATE=$(date -u +'%Y-%m-%d')

# Prefer a real compare against the previous release. Everything here is
# best-effort: release notes must never be the reason a build is reported as
# failed, so network/API errors fall back to the local git history.
CHANGES=""
PREV=""
if [[ -n "$REPO" ]]; then
    PREV=$(gh release list --repo "$REPO" --limit 10 --json tagName \
             -q '.[].tagName' 2>/dev/null \
           | grep -v -x "$TAG" | head -1 || true)
fi
if [[ -n "$PREV" && -n "$HASH" && -n "$REPO" ]]; then
    echo "Comparing $PREV...$HASH"
    CHANGES=$(gh api -H "Accept: application/vnd.github+json" \
        "/repos/$REPO/compare/$PREV...$HASH" \
        -q '.commits
            | sort_by(.commit.author.date)
            | reverse
            | .[]
            | select(
                (.commit.message | contains("workflow") | not)
                and (.commit.message | contains("Merge pull request #") | not)
                and (.commit.message | contains("Merge remote-tracking branch") | not)
              )
            | "- `\(.sha[0:7])` \(.commit.message | gsub("\n"; " "))"' \
        2>/dev/null || true)
fi
if [[ -z "$CHANGES" ]]; then
    echo "compare unavailable - falling back to local git log"
    CHANGES=$(git log -20 --pretty=format:'- `%h` %s' 2>/dev/null || true)
fi
if [[ -z "$CHANGES" ]]; then
    CHANGES="- 无变更记录（首次发布或 compare API 不可用）"
fi

TEMPLATE="$(cd "$(dirname "$0")/.." && pwd)/release-notes-template.md"
if [[ ! -f "$TEMPLATE" ]]; then
    echo "template not found: $TEMPLATE" >&2
    exit 1
fi

python3 - "$TEMPLATE" "$OUT" "$TAG" "$VERSION" "$DATE" "$HASH" "$CHANGES" <<'PY'
import pathlib, sys

tpl_path, out_path, tag, version, date, git_hash, changes = sys.argv[1:]
text = pathlib.Path(tpl_path).read_text(encoding="utf-8")
text = (text.replace("{{TAG_NAME}}", tag)
            .replace("{{RELEASE_VERSION}}", version)
            .replace("{{DATE}}", date)
            .replace("{{GIT_HASH}}", git_hash or "unknown")
            .replace("{{CHANGES}}", changes))
pathlib.Path(out_path).write_text(text, encoding="utf-8")
PY

echo "Wrote $OUT ($(wc -c < "$OUT") bytes) for $TAG"
