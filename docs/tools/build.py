#!/usr/bin/env python3
"""build.py, build.py --units <language> ..., build.py --check -- the
chapters ./mkp writes, in the other languages of The Scaly Book; and the
book held against its files, the pages the site has had, and the sources.
None of it needs an engine.

The chapters of the set docs/scaly-book.xml are written by hand, or by
./mkp (scaly/generated-*.xml, scaly/grammar.xml: the tests and the grammar
written as DocBook). A chapter of a set in another language is written by
hand too, scaly/chapters/<language>/<name>.xml -- but the ones ./mkp writes
are made by this script, from the English file and one of translations:

  scaly/<language>/units.txt        the units: every text of those files a
                                    reader reads -- a title, a paragraph,
                                    the head of a column, the word behind
                                    an entry of the index --, in English
                                    and in the language. Written by hand
                                    are the translations, and only they.
  scaly/<language>/<name>.xml       the English file with every text
                                    replaced by its translation: programs,
                                    results, productions and IDs are the
                                    English file's, byte for byte

A unit is found by its English text. So a text that changed in tests/*.sgm
or scaly.sgm has no translation after the next ./mkp, no English text comes
into a chapter of another language, and --check says which unit it is and
what to do:

  build.py --units <language>   writes units.txt anew: the texts the
                                English files have now, in their order, each
                                with the translation it had; one that is new
                                marked "???" (with the translation of the
                                text it was, where a text changed a little);
                                those nothing uses any more in a list at the
                                end, which --check refuses until they are
                                taken out
  build.py                      writes the chapters of every language that
                                has a units.txt; one that lacks a
                                translation is not written, and it is said
                                which

--check writes nothing and holds:

  the set      every entity of docs/scaly-book.xml names a file that is
               there, and is used, in the set or in a chapter; every file
               under docs/scaly/chapters/ is a chapter of the set
  the IDs      an xml:id is said once in the whole set (the pages of HTML
               and the places in them are named after the IDs)
  addresses    every page that lies in docs/website/lang/ (<name>.htm:
               the pages the site has had) is still made: a book, a
               part, a chapter, an appendix or an index of the set has
               the ID <name> ("index-index" is the index with the ID
               "index"). A chapter that loses its ID takes an address of
               the site away.
  the units    of every language: each English text has its translation,
               which names the code the English names; no unit is used by
               nothing; the chapters are what the units give
  names.py     what the Developer's Guide marks up as a name of the
               sources is one (the script beside this one)
  languages.py a set in another language is the English one chapter by
               chapter (the script beside this one)

What fails is said a line each and the status is 1. Only the standard
library."""
import difflib
import glob
import os
import re
import subprocess
import sys
from xml.parsers import expat

HERE = os.path.dirname(os.path.abspath(__file__))
BOOK = os.path.dirname(HERE)
SET = 'scaly-book.xml'
ENTITY = re.compile(r'<!ENTITY\s+([^\s%]+)\s+SYSTEM\s+(?:"([^"]*)"|\'([^\']*)\')\s*>')
COMMENT = re.compile(r'<!--.*?-->', re.S)
PAGES = ('set', 'book', 'part', 'reference', 'preface', 'chapter', 'appendix', 'article', 'glossary',
         'bibliography', 'index', 'setindex', 'colophon', 'dedication', 'acknowledgements')


def text_of(path):
    with open(path, encoding='utf-8') as f:
        return COMMENT.sub('', f.read())


# ------------------------------------- the chapters of the other languages

# The files ./mkp writes, in the order the set takes them in
GENERATED = ('grammar.xml', 'generated-definitions.xml', 'generated-expressions.xml',
             'generated-choose.xml', 'generated-controlflow.xml')
# What a file of them is made of: elements whose text is a unit; elements
# whose content is a program, a result, a name, a production, and is the
# same in every language; and elements that only hold others.
TEXTS = ('title', 'para', 'entry', 'primary', 'secondary')
SAME = ('literal', 'programlisting', 'screen', 'code', 'lhs', 'rhs')
HOLD = ('section', 'informaltable', 'tgroup', 'colspec', 'thead', 'tbody', 'row', 'indexterm',
        'productionset', 'production')
TAG = re.compile(r'<!--.*?-->|<(/?)([A-Za-z][\w.:-]*)((?:\s[^<>]*?)?)(/?)>', re.S)
MARK = re.compile(r'----- ([a-z]+) -----(?: (.*))?')
UNUSED = '===== no longer used ====='
OPEN, ALIKE = '???', '='


def spaced(text):
    return ' '.join(text.split())


def pieces(name, text):
    """A generated file cut into what stays as it is (a string) and its
    units (kind, text, where): the file is the pieces, one behind the
    other. A text that stands where this script knows none is an error, and
    not English in a chapter of another language."""
    out, at, place = [], 0, ''
    here = lambda where: 'docs/scaly/%s:%d' % (name, text.count('\n', 0, where) + 1)

    def stays(to):
        """What lies between two elements: white space."""
        if text[at:to].strip():
            raise SystemExit('build: %s: a text outside the elements this script knows: %s' % (here(at), spaced(text[at:to])[:80]))
        out.append(text[at:to])
    while True:
        m = TAG.search(text, at)
        if m is None:
            stays(len(text))
            break
        stays(m.start())
        closes, element, attributes, empty = m.groups()
        if element is None or closes or empty or element in HOLD:
            if element is not None and element not in HOLD:
                raise SystemExit('build: %s: <%s%s> where this script knows none' % (here(m.start()), closes, element))
            ident = re.search(r"""\sxml:id\s*=\s*["']([^"']*)""", attributes or '')
            if ident:
                place = ident.group(1)
            out.append(m.group(0))
            at = m.end()
            continue
        end = text.find('</%s>' % element, m.end())
        if element not in TEXTS + SAME or end < 0:
            raise SystemExit('build: %s: <%s>, which this script does not know: is what it holds a text to translate? (TEXTS, SAME, HOLD of docs/tools/build.py)' % (here(m.start()), element))
        inner = text[m.end():end]
        at = end + len('</%s>' % element)
        alone = re.fullmatch(r'\s*<(\w+)\b[^<>]*>(?:(?!</\1>).)*</\1>\s*', inner, re.S)
        if element in SAME or (alone and alone.group(1) in SAME) or not inner.strip():
            out.append(text[m.start():at])
            continue
        kind = {'entry': 'head', 'primary': 'index', 'secondary': 'index'}.get(element, element)
        # (an entry of the index is a name and a word behind it: the word is the unit)
        name_and_word = re.fullmatch(r'(<code>.*?</code> )(\([^<>]*\))', inner, re.S) if kind == 'index' else None
        kept = name_and_word.group(1) if name_and_word else ''
        out.append(m.group(0) + kept)
        out.append((kind, spaced(inner[len(kept):]), name if kind in ('head', 'index') else '%s: %s' % (name, place)))
        out.append('</%s>' % element)
    return out


def english(name):
    with open(os.path.join(BOOK, 'scaly', name), encoding='utf-8', newline='') as f:
        return f.read()


def units_needed():
    """The units of the English files, each once, in the order of the set."""
    needed, seen = [], set()
    for name in GENERATED:
        for piece in pieces(name, english(name)):
            if not isinstance(piece, str) and piece[:2] not in seen:
                seen.add(piece[:2])
                needed.append({'kind': piece[0], 'en': piece[1], 'place': piece[2], 'own': []})
    return needed


def shown(language):
    return 'docs/scaly/%s/units.txt' % language


def named(kind, text, place=''):
    """A unit in a message: its kind, how it begins, where it stands."""
    return '%s "%s"' % (kind, text if len(text) < 100 else text[:90].rstrip() + ' ...') + (' (%s)' % place if place else '')


def units_read(language):
    """The file of units as (units, unused)."""
    with open(os.path.join(BOOK, 'scaly', language, 'units.txt'), encoding='utf-8') as f:
        lines = f.read().split('\n')
    units, unused = [], []
    into, unit, half = units, None, None
    for n, line in enumerate(lines):
        line = line.rstrip()
        mark = MARK.fullmatch(line)
        if line == UNUSED:
            into, unit = unused, None
        elif mark and mark.group(1) == 'en':
            kind, _, place = (mark.group(2) or 'para').partition(' ')
            unit = {'kind': kind, 'place': place.strip(), 'en': [], 'own': []}
            half = 'en'
            into.append(unit)
        elif mark:
            if mark.group(1) != language or unit is None or half != 'en':
                raise SystemExit('build: %s:%d: "%s" does not follow the English text of a unit' % (shown(language), n + 1, line))
            half = 'own'
        elif unit is not None:
            unit[half].append(line)
        # (what stands before the first unit is the file's head: this script writes it)
    for unit in units + unused:
        unit['en'] = spaced(' '.join(unit['en']))
        while unit['own'] and not unit['own'][-1]:
            unit['own'].pop()
        while unit['own'] and not unit['own'][0]:
            unit['own'].pop(0)
    return units, unused


def translation(unit):
    """What a unit says in the language; None while nobody wrote it."""
    text = spaced(' '.join(unit['own']))
    return None if text == '' or text.startswith(OPEN) else unit['en'] if text == ALIKE else text


def codes(text):
    """What a text marks up, element by element."""
    return set(re.sub(r'\s+', ' ', m.group(0)) for m in re.finditer(r'<(\w+)\b[^<>]*>(?:(?!</\1>).)*</\1>', text, re.S))


def faulty(unit):
    """What is wrong with the translation of a unit, if anything."""
    text = translation(unit)
    where = named(unit['kind'], unit['en'], unit['place'])
    if text is None:
        return 'no translation of: ' + where
    try:
        expat.ParserCreate().Parse('<unit>%s</unit>' % text, True)
    except expat.ExpatError as error:
        return 'the translation is no XML (%s): %s' % (error, where)
    ours, theirs = codes(unit['en']), codes(text)
    if ours != theirs:
        return 'the translation marks up other names than the English, ' + '; '.join(
            ['it lacks ' + ' '.join(sorted(ours - theirs))] * bool(ours - theirs)
            + ['it has ' + ' '.join(sorted(theirs - ours)) + ', which the English has not'] * bool(theirs - ours)) + ': ' + where
    return None


HEAD = '''The texts of the chapters ./mkp writes (docs/scaly/generated-*.xml and
docs/scaly/grammar.xml), in the language "%(language)s": docs/tools/build.py writes
docs/scaly/%(language)s/generated-*.xml and docs/scaly/%(language)s/grammar.xml from the
English files and these units.

A unit is one text -- a title, a paragraph (para), the head of a column, a
word behind an entry of the index -- and stands here twice: under
"----- en -----" the English one as DocBook has it, under "----- %(language)s -----" its
translation, as DocBook too, with the elements of the English one. Lines are
broken as one likes. A unit's kind and the first place it stands in follow
the first mark.

"%(open)s" is a unit nobody translated yet: a chapter that needs it is not
written. Where the English text changed a little, the translation of the text
it was stands behind a line that begins with "%(open)s", to be made right: that
line is taken away then. "%(alike)s" alone says that the text is the same here.

Only the translations are written by hand. The English texts, their order,
the units that are new and, at the end, those no longer used are written by

    python3 docs/tools/build.py --units %(language)s

which keeps every translation; python3 docs/tools/build.py then writes the
chapters. `python3 docs/tools/build.py --check` says when either is owed.
This head is the script's too.
'''


def wrapped(text, width=78):
    lines, line = [], ''
    for word in text.split(' '):
        if line and len(line) + 1 + len(word) > width:
            lines.append(line)
            line = word
        else:
            line = word if not line else line + ' ' + word
    return '\n'.join(lines + [line])


def units_write(language):
    """--units: the file of a language written anew, with every translation
    there is."""
    needed = units_needed()
    path = os.path.join(BOOK, 'scaly', language, 'units.txt')
    units, unused = units_read(language) if os.path.isfile(path) else ([], [])
    known = {}
    for unit in units + unused:
        # (of two units for one text, the one somebody translated)
        key = (unit['kind'], unit['en'])
        if key not in known or translation(known[key]) is None:
            known[key] = unit
    wanted = {(unit['kind'], unit['en']) for unit in needed}
    gone = [unit for key, unit in known.items() if key not in wanted and translation(unit) is not None]
    for unit in needed:
        unit['own'] = known[(unit['kind'], unit['en'])]['own'] if (unit['kind'], unit['en']) in known else []
        if not unit['own']:
            # (a text that changed a little: what the one before it said is laid under the mark)
            for near in difflib.get_close_matches(unit['en'], [was['en'] for was in gone if was['kind'] == unit['kind']], 1, 0.6):
                was = next(was for was in gone if was['en'] == near and was['kind'] == unit['kind'])
                unit['own'] = ['%s so far, for the text at the end of this file that begins "%s":' % (OPEN, ' '.join(near.split(' ')[:5]))] + was['own']
    out = [HEAD % {'language': language, 'open': OPEN, 'alike': ALIKE}]
    for part in (needed, gone):
        if part is gone and gone:
            out += [UNUSED, '']
        for unit in part:
            out += ['----- en ----- %s %s' % (unit['kind'], unit['place']), wrapped(unit['en']), '----- %s -----' % language]
            out += (unit['own'] or [OPEN]) + ['']
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8') as f:
        f.write('\n'.join(out))
    print('build: %s: %d units, %d without a translation ("%s"), %d no longer used' % (
        shown(language), len(needed), sum(translation(unit) is None for unit in needed), OPEN, len(gone)))


def chapter_in(language, name, units, lacking):
    """A generated chapter in a language. What it lacks goes into lacking."""
    out = []
    for piece in pieces(name, english(name)):
        if isinstance(piece, str):
            out.append(piece)
            continue
        kind, text, place = piece
        unit = units.get((kind, text))
        wrong = faulty(unit) if unit else 'no unit for a text of the English file (build.py --units %s lays it in): %s' % (language, named(kind, text, place))
        if wrong and wrong not in lacking:
            lacking.append(wrong)
        out.append(translation(unit) if unit and not wrong else text)
    # (the comments at the head say who wrote the English file)
    made = ''.join(out)
    while re.match(r'\s*<!--.*?-->\n?', made, re.S):
        made = re.sub(r'\A\s*<!--.*?-->\n?', '', made, flags=re.S)
    return ('<!-- Written by docs/tools/build.py from docs/scaly/%s and docs/scaly/%s/units.txt: do not edit -->\n' % (name, language)) + made


def languages():
    return sorted(os.path.basename(os.path.dirname(path)) for path in glob.glob(os.path.join(BOOK, 'scaly', '*', 'units.txt')))


def build(checking, failed):
    """The generated chapters of every language: written, or held."""
    for language in languages():
        before = len(failed)
        read, unused = units_read(language)
        units = {(unit['kind'], unit['en']): unit for unit in read}
        wanted = {(unit['kind'], unit['en']) for unit in units_needed()}
        lacking, other = [], []
        for name in GENERATED:
            mine = []
            made = chapter_in(language, name, units, mine)
            lacking += [wrong for wrong in mine if wrong not in lacking]
            path = os.path.join(BOOK, 'scaly', language, name)
            try:
                with open(path, encoding='utf-8', newline='') as f:
                    there = f.read()
            except OSError:
                there = None
            if mine:
                if not checking:
                    print('build: docs/scaly/%s/%s is NOT written' % (language, name))
            elif checking and there != made:
                other.append('docs/scaly/%s/%s: is not what docs/scaly/%s and the units give -- python3 docs/tools/build.py writes it' % (language, name, name))
            elif not checking and there != made:
                with open(path, 'w', encoding='utf-8', newline='') as f:
                    f.write(made)
                print('build: docs/scaly/%s/%s written' % (language, name))
        failed += ['%s: %s' % (shown(language), wrong) for wrong in lacking]
        for unit in read + unused:
            if unit in unused or (unit['kind'], unit['en']) not in wanted:
                failed.append('%s: a unit no English file uses, to be taken out by hand%s: %s' % (
                    shown(language), '' if unit in unused else ' (build.py --units %s lists them at the end)' % language, named(unit['kind'], unit['en'])))
        keys = [(unit['kind'], unit['en']) for unit in read]
        for key in sorted({key for key in keys if keys.count(key) > 1}):
            failed.append('%s: a unit is there twice: %s' % (shown(language), named(*key)))
        failed += other
        if len(failed) == before:
            print('build: "%s" has the %d chapters ./mkp writes, from %d units, each found by its English text' % (language, len(GENERATED), len(read)))


def check():
    failed = []
    try:
        the_set = text_of(os.path.join(BOOK, SET))
    except OSError as error:
        print('docs/%s: is not read: %s' % (SET, error))
        return 1
    entities = [(m.group(1), m.group(2) if m.group(2) is not None else m.group(3)) for m in ENTITY.finditer(the_set)]
    texts = {SET: the_set}
    for name, file in entities:
        path = os.path.join(BOOK, file)
        if not os.path.isfile(path):
            failed.append('docs/%s: the entity %s names %s, which is not there' % (SET, name, file))
            continue
        texts[file] = text_of(path)
    # every entity is used, in the set or in a chapter
    used = set()
    for text in texts.values():
        used |= set(re.findall(r'&([A-Za-z_][\w.-]*);', text[text.find(']>') + 2:] if text is the_set else text))
    for name, file in entities:
        if name not in used:
            failed.append('docs/%s: the entity %s (%s) is declared and stands nowhere' % (SET, name, file))
    # every file of the chapters is a chapter of the set
    named = {os.path.normpath(file) for _, file in entities}
    for path in sorted(glob.glob(os.path.join(BOOK, 'scaly', 'chapters', '*.xml'))):
        if os.path.normpath(os.path.relpath(path, BOOK)) not in named:
            failed.append('docs/%s: is a chapter of no entity of the set' % os.path.relpath(path, BOOK))
    # an ID once
    where = {}
    pages = set()
    for file, text in texts.items():
        for m in re.finditer(r'<([A-Za-z][\w.:-]*)\b([^<>]*?)/?>', text):
            found = re.search(r'(?:^|\s)xml:id\s*=\s*(?:"([^"]*)"|\'([^\']*)\')', m.group(2))
            if not found:
                continue
            ident = found.group(1) if found.group(1) is not None else found.group(2)
            if ident in where:
                failed.append('docs/%s: the ID "%s" is said again (docs/%s has it)' % (file, ident, where[ident]))
            else:
                where[ident] = file
            if m.group(1) in PAGES:
                pages.add('index-index' if ident == 'index' else ident)
    # the pages the site has had
    site = os.path.join(BOOK, 'website', 'lang')
    had = sorted(os.path.basename(p)[:-4] for p in glob.glob(os.path.join(site, '*.htm')))
    for name in had:
        if name not in pages:
            failed.append('docs/website/lang/%s.htm: a page of the site, and nothing of the set that has a page has the ID "%s"' % (name, name))
    build(True, failed)
    for line in failed:
        print(line)
    books = len(re.findall(r'<book\b', the_set))
    if not failed:
        print('build: the set holds: %d books, %d entities with their files, %d IDs each said once, %d pages of the site still made'
              % (books, len(entities), len(where), len(had)))
    other = 1 if failed else 0
    for script in ('names.py', 'languages.py'):
        held = subprocess.run([sys.executable, '-I', os.path.join(HERE, script)], capture_output=True, text=True)
        print((held.stdout + held.stderr).rstrip('\n'))
        other += held.returncode != 0
    if other:
        print('build: FAIL')
    return 1 if other else 0


def main():
    args = sys.argv[1:]
    if args == ['--check']:
        return check()
    if len(args) > 1 and args[0] == '--units' and all(re.fullmatch('[a-z]+', a) and a != 'en' for a in args[1:]):
        for language in args[1:]:
            units_write(language)
        return 0
    if args:
        sys.stderr.write(__doc__)
        return 2
    if not languages():
        print('build: no other language has a docs/scaly/<language>/units.txt: nothing to build (--check holds the set; ./mkp writes the generated chapters)')
        return 0
    failed = []
    build(False, failed)
    for line in failed:
        print(line)
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
