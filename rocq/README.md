# Standard-library Rocq translation

This directory contains the computational mappings, translation scripts, and
checked Rocq snapshot for the Lambdapi standard library at the repository root.
The pipeline exports Lambdapi proof terms through Dedukti to Rocq. Computational
primitives map to native Rocq operations or explicit Rocq definitions; library
theorem proofs are translated rather than replaced with handwritten proofs.

## Layout

| Path | Role |
| --- | --- |
| `rocq_files/mappings.v` | Native carriers and computational definitions, including inhabited type codes, parity, and list operations |
| `rocq_files/mappings.lp` | Source-symbol mappings used by the Rocq exporter |
| `rocq_files/mappings-Z.lp` | Module-specific mappings for integer translation |
| `rocq_files/encoding.lp` | Simple type theory encoding used by the exporter |
| `scripts/translate_stdlib_to_rocq.sh` | Complete LP -> DK -> Rocq translation and checking |
| `scripts/dk_to_rocq_minimal.sh` | Import reconstruction, identifier handling, and Rocq export |
| `scripts/filter_dk_declarations.py` | Exact declaration selection with dependency checks |
| `excluded-declarations.json` | Qualified names and recorded reasons for deferred declarations |
| `stdlib/` | Generated, checked `.v` snapshot, `order.txt`, and `_CoqProject` |
| `build/` | Ignored regeneration outputs, raw/filtered DK, and logs |

The root Lambdapi sources retain their ordinary opacity annotations. The
translator removes opacity only in its temporary copy. It never changes the
source proof bodies to make a Rocq theorem pass.

## Check the snapshot

With Rocq 9.2 available:

```sh
make -C rocq
```

To choose the compiler explicitly:

```sh
make -C rocq COQC=/path/to/coqc
```

## Regenerate

With Lambdapi and Rocq available, run from the repository root:

```sh
bash rocq/scripts/translate_stdlib_to_rocq.sh
```

The default source is this repository. An optional first argument selects
another stdlib checkout. `COQC` selects the Rocq compiler;
`STDLIB_BUILD_DIR` selects a disposable output directory (the script replaces
that directory); `STDLIB_EXCLUSIONS` selects a different exclusion list.
The generated files are written to `rocq/build/rocq/` by default, leaving the
committed snapshot untouched. After a successful run, refresh the snapshot:

```sh
cp rocq/build/rocq/*.v rocq/build/rocq/order.txt \
  rocq/build/rocq/_CoqProject rocq/stdlib/
```

Regeneration writes `order.txt` and `_CoqProject` from the checked module
order, including `mappings.v`. Filter checks can be run with:

```sh
python3 rocq/scripts/test_filter_dk_declarations.py
```

## Current coverage

The source baseline for this update is `42fdcbf07e7fd2e3318d74b37599bea2cdcf6b73`.
All 21 configured modules check: 858 DK declarations are retained and 46
new declarations explicitly deferred. Counts include mapped primitives as well
as translated proofs.

| Module | Deferred declarations | Current boundary |
| --- | ---: | --- |
| Bool | 3 | XOR computation |
| Prod | 7 | New product induction and dependent results |
| Nat | 20 | Division by two and bit operations |
| Z | 7 | Equivalence-lemma import needed by order/multiplication proofs |
| List | 9 | Split, merge, and mergesort computation |

The exclusion file records exact names, failure messages, and dependencies.
Its protected declarations include `Conj.conj_transform` and the parity
results needed by `Pos.val_inj`. A failed build does not silently add exclusions.
No previously supported theorem is excluded, and no theorem shim or admission
is introduced by this translation support. Source-declared assumptions remain
assumptions in the target.

The new modules Coprod, DepProd, NaryFun, Polymorphism, Quotient,
QuotientExample, and Subset have not yet been added to the translation targets.
ExtraRules remains excluded because its optional rewrite rules do not match
native Rocq computation. Tactic and Univ remain available as source context.

The older `RocqCompatibleStdlib/` workspace experiment was the source of this
support. This repository now keeps a versioned copy alongside the matching
Lambdapi sources. Existing external pipeline paths have not been changed.
