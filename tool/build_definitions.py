"""Builds assets/words/definitions.txt from WordNet 3.0.

Get https://wordnetcode.princeton.edu/3.0/WNdb-3.0.tar.gz, unpack it, then:
    python tool/build_definitions.py path/to/dict

Each output line is "word<TAB>definition", or "word<TAB>=base" for a form
such as TRAINS that shares the definition of its base word. Hand-written
entries in tool/definitions_extra.txt win over WordNet.
"""
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
words_dir = root / 'assets' / 'words'
wn = Path(sys.argv[1])
MAX = 80

RUDE = re.compile(
    r'offensive|obscene|vulgar|disparag|derogat|ethnic slur|sexual|intercourse|'
    r'penis|vagina|genital|coitus|prostitut|copulat|\brape|breasts|feces|buttocks|'
    r'\bnegro|\bslut|\bwhore|fuck|masturbat|orgasm|\bsex\b|contempt', re.I)


def read_list(path):
    out = set()
    for line in path.read_text(encoding='utf8').splitlines():
        w = line.strip().lower()
        if re.fullmatch('[a-z]{2,15}', w):
            out.add(w)
    return out


def shorten(gloss):
    g = re.split(r';\s|:\s*"|\s"', gloss.strip())[0].strip()
    g = re.sub(r'^\([^)]*\)\s*', '', g).rstrip(' ;:,')
    if len(g) > MAX:
        g = re.sub(r'\s*\([^)]*\)', '', g)
    if len(g) > MAX:
        cut = g[:MAX - 1]
        comma = cut.rfind(', ')
        g = cut[:comma] if comma > 35 else cut[:cut.rfind(' ')].rstrip(',;:( ') + '…'
    return g


playable = (read_list(words_dir / 'enable1.txt') | read_list(words_dir / 'extra.txt')) \
    - read_list(words_dir / 'blocked.txt')

# How often each sense is used, from WordNet's tagged texts.
count = {}
for line in open(wn / 'index.sense', encoding='latin-1'):
    key, offset, _, n = line.split()
    lemma, rest = key.split('%')
    pos = {'1': 'n', '2': 'v', '3': 'a', '4': 'r', '5': 'a'}[rest[0]]
    count[lemma, pos, offset] = int(n)

best = {}  # (word, pos) -> (uses, definition)
for name, pos in (('noun', 'n'), ('verb', 'v'), ('adj', 'a'), ('adv', 'r')):
    data = {}
    for line in open(wn / f'data.{name}', encoding='latin-1'):
        if line.startswith('  '):
            continue
        head, gloss = line.split(' | ', 1)
        f = head.split()
        size = int(f[3], 16)
        data[f[0]] = ({re.sub(r'\(.*\)$', '', w) for w in f[4:4 + 2 * size:2]}, gloss)
    for line in open(wn / f'index.{name}', encoding='latin-1'):
        if line.startswith('  '):
            continue
        f = line.split()
        word = f[0]
        if not re.fullmatch('[a-z]{2,15}', word):
            continue
        for offset in f[-int(f[2]):]:
            forms, gloss = data[offset]
            # Skip names and abbreviations (AN, Ra) and rude senses.
            if word not in forms or RUDE.search(gloss):
                continue
            best[word, pos] = (count.get((word, pos, offset), 0), shorten(gloss))
            break

extra, irregular = {}, {}
for line in (root / 'tool' / 'definitions_extra.txt').read_text(encoding='utf8').splitlines():
    if not line.strip() or line.startswith('#'):
        continue
    word, text = line.split(' ', 1)
    if text.startswith('='):
        irregular[word] = text[1:]
    else:
        extra[word] = text


def bases(w):
    """Possible (base, part of speech) pairs for an inflected word."""
    if w.endswith('s') and not w.endswith('ss'):
        yield w[:-1], 'nv'
        if w.endswith('es'):
            yield w[:-2], 'nv'
        if w.endswith('ies'):
            yield w[:-3] + 'y', 'nv'
        if w.endswith('ves'):
            yield w[:-3] + 'f', 'n'
            yield w[:-3] + 'fe', 'n'
    if w.endswith('men'):
        yield w[:-3] + 'man', 'n'
    for end, pos in (('ed', 'v'), ('ing', 'v'), ('er', 'a'), ('est', 'a')):
        if w.endswith(end):
            stem = w[:-len(end)]
            yield stem, pos
            yield stem + 'e', pos
            if len(stem) > 2 and stem[-1] == stem[-2]:
                yield stem[:-1], pos
            if stem.endswith('i'):
                yield stem[:-1] + 'y', pos


def direct(w):
    if w in extra:
        return extra[w]
    found = [best[w, p] for p in 'nvar' if (w, p) in best]
    return max(found, key=lambda t: t[0])[1] if found else None


def base_of(w):
    found = []
    for b, poses in bases(w):
        if b not in playable:
            continue
        if b in extra:
            found.append((1, b))
        found += [(best[b, p][0], b) for p in poses if (b, p) in best]
    return max(found, key=lambda t: t[0])[1] if found else None


out, missing = {}, []
for w in sorted(playable):
    if w in irregular:
        out[w] = '=' + irregular[w]
    elif d := direct(w):
        out[w] = d
    elif b := base_of(w):
        out[w] = '=' + b
    else:
        missing.append(w)
for w, d in out.items():
    assert not d.startswith('=') or direct(d[1:]), (w, d)

(words_dir / 'definitions.txt').write_text(
    ''.join(f'{w}\t{d}\n' for w, d in out.items()), encoding='utf8', newline='\n')
print(f'{len(out)} of {len(playable)} words defined')
for n in range(2, 9):
    total = [w for w in playable if len(w) == n]
    print(n, f'{sum(w in out for w in total) / len(total):.0%}', end='  ')
print()
if '-v' in sys.argv:
    print('missing 2-3 letters:', *[w for w in missing if len(w) < 4])
    print('missing extra.txt:', *[w for w in missing if w in read_list(words_dir / 'extra.txt')])
    print('missing 4:', *[w for w in missing if len(w) == 4])
