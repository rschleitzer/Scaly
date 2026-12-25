"""python3 parity.py <book.xml> <translated.xml> -- the translated book has
the English one's chapters and sections, by id and in order, and in each the
same programs, screens and formulas (mml:math), character for character:
they are written once and stand in both. And the two have their index terms
at the same places: in each section as many terms that make a place in the
index (a term that only says "see" is its language's own -- the German index
leads from Loss to Fehler, the English one has no such line). The words of a
term are its language's and are not compared. No index term has an id: the
ids of a chapter are its sections' here and name its programs for
tests/book/listings.py.

python3 parity.py --chapters <book.xml> -- the book's chapter files, in the
order of its entities (what tests/book/run.sh runs).
"""
import os
import re
import sys

ENTITY = re.compile(r'<!ENTITY\s+\S+\s+SYSTEM\s+"([^"]+)"\s*>')
TOKEN = re.compile(r'xml:id="([^"]+)"|<programlisting[^>]*>(.*?)</programlisting>|<screen>(.*?)</screen>'
                   r'|<mml:math[^>]*>(.*?)</mml:math>', re.S)
INDEXED = re.compile(r'xml:id="([^"]+)"|<indexterm\b([^>]*?)(?:/>|>(.*?)</indexterm>)', re.S)


def chapters(book):
    base = os.path.dirname(book)
    return [os.path.join(base, f) for f in ENTITY.findall(open(book, encoding='utf-8').read())]


def outline(book):
    items = []
    for chapter in chapters(book):
        for m in TOKEN.finditer(without_terms(open(chapter, encoding='utf-8').read())):
            if m.group(1):
                items.append(('id', m.group(1)))
            elif m.group(2) is not None:
                items.append(('program', m.group(2)))
            elif m.group(3) is not None:
                items.append(('screen', m.group(3)))
            else:
                items.append(('formula', m.group(4)))
    return items


def indexed(book):
    """The index terms of a book that make a place, counted by the id they
    stand behind: [(id, count)] in the order of the book, and the terms
    that have an id of their own."""
    counts, with_id = [], []
    for chapter in chapters(book):
        text = open(chapter, encoding='utf-8').read()
        for m in INDEXED.finditer(text):
            if m.group(1):
                counts.append([m.group(1), 0])
            else:
                if 'xml:id=' in m.group(2):
                    with_id.append('%s: %s' % (chapter, m.group(0)[:80]))
                if '<see>' not in (m.group(3) or '') and counts:
                    counts[-1][1] += 1
    return counts, with_id


def without_terms(text):
    return re.sub(r'<indexterm\b[^>]*?(?:/>|>.*?</indexterm>)', '', text, flags=re.S)


if sys.argv[1] == '--chapters':
    print(' '.join(chapters(sys.argv[2])))
    sys.exit(0)
english, other = outline(sys.argv[1]), outline(sys.argv[2])
bad = 0
for k in range(max(len(english), len(other))):
    a = english[k] if k < len(english) else None
    b = other[k] if k < len(other) else None
    if a != b:
        where = next((v for kind, v in reversed(english[:k + 1]) if kind == 'id'), 'the beginning')
        print('parity.py: %s differs from %s after %s: %s against %s'
              % (sys.argv[2], sys.argv[1], where,
                 b[0] + ' ' + b[1][:60].strip() if b else 'nothing',
                 a[0] + ' ' + a[1][:60].strip() if a else 'nothing'))
        bad += 1
        break
print('parity: %d ids, programs, screens and formulas alike' % len(english) if not bad else 'parity: FAIL')
# the index terms, section by section
(mine, mine_ids), (theirs, their_ids) = indexed(sys.argv[1]), indexed(sys.argv[2])
wrong = 0
for line in mine_ids + their_ids:
    print('parity.py: an index term with an id: ' + line)
    wrong += 1
theirs_by_id = dict((k, n) for k, n in theirs)
for k, n in mine:
    if theirs_by_id.get(k, 0) != n:
        print('parity.py: %s has %d index terms that make a place behind %s, %s has %d'
              % (sys.argv[1], n, k, sys.argv[2], theirs_by_id.get(k, 0)))
        wrong += 1
mine_by_id = dict((k, n) for k, n in mine)
for k, n in theirs:
    if k not in mine_by_id and n:
        print('parity.py: %s has %d index terms behind %s, which %s has not' % (sys.argv[2], n, k, sys.argv[1]))
        wrong += 1
print('parity: %d index terms at the same places, section by section' % sum(n for k, n in mine)
      if not wrong else 'parity: FAIL (index terms)')
sys.exit(1 if bad or wrong else 0)
