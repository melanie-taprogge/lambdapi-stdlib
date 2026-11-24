COQC ?= coqc

.PHONY: all check regenerate clean
all: check

check:
	cd stdlib && set -e; while IFS= read -r module; do "$(COQC)" "$$module"; done < order.txt

regenerate:
	COQC="$(COQC)" bash scripts/translate_stdlib_to_rocq.sh

clean:
	find stdlib \( -name "*.vo" -o -name "*.vos" -o -name "*.vok" -o -name "*.glob" -o -name ".*.aux" \) -delete
