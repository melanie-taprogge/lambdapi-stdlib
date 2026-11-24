#!/usr/bin/env bash
set -euo pipefail

if LC_ALL=C locale -a 2>/dev/null | grep -qi '^C\.UTF-8$'; then
  PIPELINE_UTF8_LOCALE="C.UTF-8"
else
  PIPELINE_UTF8_LOCALE="en_US.UTF-8"
fi
export LC_ALL="$PIPELINE_UTF8_LOCALE"
export LC_CTYPE="$PIPELINE_UTF8_LOCALE"
export LANG="$PIPELINE_UTF8_LOCALE"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${1:-$ROOT/..}"
COQC="${COQC:-coqc}"
EXCLUSIONS="${STDLIB_EXCLUSIONS:-$ROOT/excluded-declarations.json}"

BUILD="${STDLIB_BUILD_DIR:-$ROOT/build}"
LP="$BUILD/lp"
DK="$BUILD/dk"
FILTERED_DK="$BUILD/filtered-dk"
ROCQ="$BUILD/rocq"
LOG="$BUILD/logs"

MODULES=(
  Prop Set FOL Eq Bool Classic Comp HOL Impred FunExt PropExt Epsilon
  Prod String Option Nat Pos Z List Conj Disj
)

if [ ! -d "$SRC" ]; then
  echo "Source stdlib directory does not exist: $SRC" >&2
  exit 2
fi

rm -rf "$BUILD"
mkdir -p "$LP" "$DK" "$FILTERED_DK" "$ROCQ" "$LOG"
cp "$EXCLUSIONS" "$BUILD/excluded-declarations.json"

find "$SRC" -maxdepth 1 -name '*.lp' ! -name '*_rules.lp' ! -name 'Reduction.lp' ! -name 'ExtraRules.lp' -exec cp {} "$LP"/ \;
cp "$SRC/lambdapi.pkg" "$LP/lambdapi.pkg"
cp "$ROOT/rocq_files/"* "$ROCQ"/

perl -0pi -e 's/(?:\bopaque[[:space:]]+)+(?=symbol\b)//g' "$LP"/*.lp

cat > "$ROCQ/_CoqProject" <<'EOF'
-Q . ""
EOF
printf '%s\n' mappings.v > "$ROCQ/order.txt"
printf '%s\n' mappings.v >> "$ROCQ/_CoqProject"

echo "Compiling Rocq mapping file"
(
  cd "$ROCQ"
  "$COQC" mappings.v
) >"$LOG/mappings.coqc.out" 2>"$LOG/mappings.coqc.err" || {
  echo "Failed to compile mappings.v"
  echo "See $LOG/mappings.coqc.err"
  exit 1
}

for mod in "${MODULES[@]}"; do
  if [ ! -f "$LP/$mod.lp" ]; then
    continue
  fi

  echo "== $mod =="
  echo "  LP -> DK"
  (
    cd "$LP"
    # lambdapi.pkg already binds Stdlib to this working copy. An explicit
    # duplicate --map-dir for that same root is rejected by current Lambdapi.
    lambdapi export -o dk -v 0 "$mod.lp"
  ) >"$DK/$mod.dk" 2>"$LOG/$mod.dk.err" || {
    echo "Failed while exporting $mod.lp to DK"
    echo "See $LOG/$mod.dk.err"
    exit 1
  }

  # Keep the original DK export as evidence. Filter only the input to Rocq
  # translation, so source checking and all retained proof bodies stay intact.
  python3 "$ROOT/scripts/filter_dk_declarations.py" \
    --exclusions "$BUILD/excluded-declarations.json" --module "$mod" \
    --report "$LOG/$mod.exclusions.json" "$DK/$mod.dk" "$FILTERED_DK/$mod.dk"

  module_mapping="$BUILD/mappings-$mod.lp"
  if [ -f "$ROOT/rocq_files/mappings-$mod.lp" ]; then
    python3 - "$ROOT/rocq_files/mappings.lp" "$ROOT/rocq_files/mappings-$mod.lp" "$module_mapping" <<'PY'
import re
import sys
from pathlib import Path

base = Path(sys.argv[1])
override = Path(sys.argv[2])
out = Path(sys.argv[3])

def mapped_sources(text):
    sources = set()
    for line in text.splitlines():
        m = re.search(r"≔\s*(.*?)\s*;", line)
        if m:
            sources.add(m.group(1))
    return sources

override_text = override.read_text(encoding="utf-8")
override_sources = mapped_sources(override_text)

kept = []
for line in base.read_text(encoding="utf-8").splitlines():
    m = re.search(r"≔\s*(.*?)\s*;", line)
    if m and m.group(1) in override_sources:
        continue
    kept.append(line)

out.write_text("\n".join(kept) + "\n\n" + override_text, encoding="utf-8")
PY
  else
    cp "$ROOT/rocq_files/mappings.lp" "$module_mapping"
  fi

  echo "  DK -> Rocq"
  ENCODING="$ROOT/rocq_files/encoding.lp" \
  MAPPING="$module_mapping" \
  MAPPINGS_MODULE="mappings" \
  "$ROOT/scripts/dk_to_rocq_minimal.sh" "$FILTERED_DK/$mod.dk" "$ROCQ/$mod.v" \
    >"$LOG/$mod.stt_coq.out" 2>"$LOG/$mod.stt_coq.err" || {
      echo "Failed while exporting $mod.dk to Rocq"
      echo "Generated DK: $DK/$mod.dk"
      echo "See $LOG/$mod.stt_coq.err"
      exit 1
    }

  echo "  coqc"
  (
    cd "$ROCQ"
    "$COQC" "$mod.v"
  ) >"$LOG/$mod.coqc.out" 2>"$LOG/$mod.coqc.err" || {
    echo "First Rocq check failure: $mod.v"
    echo "Generated Rocq: $ROCQ/$mod.v"
    echo "See $LOG/$mod.coqc.err"
    exit 1
  }
  printf '%s\n' "$mod.v" >> "$ROCQ/order.txt"
  printf '%s\n' "$mod.v" >> "$ROCQ/_CoqProject"
done

python3 - "$BUILD" <<'PY'
import json
import sys
from pathlib import Path

build = Path(sys.argv[1])
config = json.loads((build / 'excluded-declarations.json').read_text())
reports = [json.loads(path.read_text()) for path in sorted((build / 'logs').glob('*.exclusions.json'))]
expected = {entry['declaration'] for entry in config['exclusions']}
removed = {name for report in reports for name in report['removed']}
if expected != removed:
    raise SystemExit('Exclusions not matched in this build: ' + ', '.join(sorted(expected - removed)))
summary = {
    'checked_modules': len(reports),
    'retained_declarations': sum(report['retained_declarations'] for report in reports),
    'excluded_declarations': len(removed),
    'modules': reports,
}
(build / 'selection-summary.json').write_text(json.dumps(summary, indent=2, ensure_ascii=False) + '\n')
print('Retained %d declarations; excluded %d explicitly listed declarations.' %
      (summary['retained_declarations'], summary['excluded_declarations']))
PY

echo "All configured stdlib modules translated and checked."
echo "Rocq output: $ROCQ"
