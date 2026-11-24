#!/usr/bin/env python3
"""Select complete declarations from Lambdapi's DK export, without editing proofs.

The DK exporter starts each declaration, import, and rewrite rule on a fresh
line. We use those command boundaries rather than deleting matching lines of a
proof body. This is deliberately a reader for exported DK, not arbitrary DK.
Rewrite rules are retained here; dk_to_rocq_minimal.sh drops them before export.
"""

import argparse
import json
import re
from pathlib import Path


IDENT = r"(?:\{\|[^|]+\|\}|[A-Za-z_][A-Za-z0-9_']*|[0-9][A-Za-z0-9_']*)"
DECL = re.compile(r"^(?:(?:def|thm|injective)\s+)*(" + IDENT + r")\s*:")
REFERENCE = re.compile(r"(" + IDENT + r")(?:\.(" + IDENT + r"))?")


def unquote(name):
    return name[2:-2] if name.startswith('{|') and name.endswith('|}') else name


def commands(text):
    """Yield (declaration name or None, original command text)."""
    current = []
    name = None
    for line in text.splitlines(keepends=True):
        match = DECL.match(line)
        boundary = match or line.startswith('#REQUIRE ') or line.startswith('[')
        if boundary:
            if current:
                yield name, ''.join(current)
            current = []
            name = unquote(match.group(1)) if match else None
        elif not current and line.strip():
            raise ValueError('Unrecognized DK export command: ' + line[:100])
        current.append(line)
    if current:
        yield name, ''.join(current)


def filter_declarations(text, module, config):
    excluded = {}
    protected = set(config.get('protected_declarations', []))
    for entry in config['exclusions']:
        key = entry['declaration']
        if key in excluded:
            raise ValueError('Duplicate exclusion: ' + key)
        if key in protected:
            raise ValueError('Required declaration cannot be excluded: ' + key)
        if '.' not in key or not entry.get('reason'):
            raise ValueError('Exclusions need a qualified name and a reason: ' + key)
        excluded[key] = entry

    selected = list(commands(text))
    declarations = {name for name, _ in selected if name is not None}
    local = {key for key in excluded if key.split('.', 1)[0] == module}
    missing = sorted(key for key in local if key.split('.', 1)[1] not in declarations)
    if missing:
        raise ValueError('Exclusion no longer matches a declaration: ' + ', '.join(missing))

    kept = []
    removed = []
    for name, command in selected:
        key = module + '.' + name if name is not None else None
        if key in excluded:
            removed.append(key)
            continue
        if name is not None:
            # Refuse to silently remove dependencies of a retained proof.
            # Current DK export uses generated variable names, while imported
            # constants carry their module qualifier.
            for match in REFERENCE.finditer(command):
                first = unquote(match.group(1))
                second = match.group(2)
                reference = first + '.' + unquote(second) if second else module + '.' + first
                if reference in excluded:
                    raise ValueError(key + ' depends on excluded ' + reference +
                                     '; assess this declaration separately')
        kept.append(command)
    return ''.join(kept), sorted(removed), len(declarations) - len(removed)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--exclusions', required=True, type=Path)
    parser.add_argument('--module', required=True)
    parser.add_argument('--report', required=True, type=Path)
    parser.add_argument('source', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    try:
        result, removed, count = filter_declarations(
            args.source.read_text(encoding='utf-8'), args.module,
            json.loads(args.exclusions.read_text(encoding='utf-8')))
    except (ValueError, KeyError) as error:
        parser.exit(1, str(error) + '\n')
    args.output.write_text(result, encoding='utf-8')
    args.report.write_text(json.dumps({
        'module': args.module, 'removed': removed, 'retained_declarations': count,
    }, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')
    for key in removed:
        print('  Excluded ' + key)


if __name__ == '__main__':
    main()
