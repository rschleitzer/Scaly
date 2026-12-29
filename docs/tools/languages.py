#!/usr/bin/env python3
"""languages.py [language ...] -- the books in another language held against
the English ones: the same set, the same chapters, the same IDs.

The set in a language lies beside the English one, in docs/:

  scaly-book.xml                the set, in English
  scaly-book.<language>.xml     the same set in another language (de)
  scaly/chapters/<name>.xml     a chapter
  scaly/chapters/<language>/<name>.xml      the same chapter there
  scaly/<name>.xml              a chapter ./mkp writes, and stdlib.xml
  scaly/<language>/<name>.xml   the same chapter there; one ./mkp writes
                                in English is made from that and from
                                scaly/<language>/units.txt by build.py

Without a language: every set that lies there beside the English one;
where there is none, one line says so and the status is 0. A language
named that has no set is a failure. What is held, of each:

  the set     the root says the language (xml:lang); the entities are
              those of the English set, in its order, each naming the
              file of the same name in a directory <language>/ beside
              the English file; and what
              the set is made of -- its books, parts and indexes with
              their IDs, and the chapters where they stand -- is the same
  a chapter   it is there in both, or in neither; the elements that have
              an ID are the same, in the same order: element by element
              and ID by ID, so that a page of one language has the name
              of the page of the other and every reference of one is a
              reference of the other (the ID of an index term is the
              language's own: an index is made anew in each); its
              listings and screens are the same, character for character
              (a program and what it prints is not translated); its
              references lead to the same places; and what it marks up as
              a name (filename, function, methodname, property,
              classname, constant, envar) is what the English one does,
              each name at least once in both -- so what names.py holds
              of the English Developer's Guide holds of every other

What differs is said a line each, with its file, and the status is 1.
Only the standard library."""
import glob
import os
import re
import sys

BOOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENTITY = re.compile(r'<!ENTITY\s+([^\s%]+)\s+SYSTEM\s+(?:"([^"]*)"|\'([^\']*)\')\s*>')
COMMENT = re.compile(r'<!--.*?-->', re.S)
NAMES = ('filename', 'function', 'methodname', 'property', 'classname', 'constant', 'envar')


def text_of(path):
    with open(path, encoding='utf-8') as f:
        return COMMENT.sub('', f.read())


def attribute(name, attributes):
    found = re.search(r'(?:^|\s)%s\s*=\s*(?:"([^"]*)"|\'([^\']*)\')' % re.escape(name), attributes)
    return None if not found else found.group(1) if found.group(1) is not None else found.group(2)


def skeleton(text):
    """What a set is made of: its elements that hold others, with their IDs,
    and the entities of its own where they stand."""
    own = {m.group(1) for m in ENTITY.finditer(text)}
    body = text[text.find(']>') + 2:] if ']>' in text else text
    out = []
    for m in re.finditer(r'<(set|book|part|reference|index|setindex)\b([^>]*)>|&([A-Za-z_][\w.-]*);', body):
        if m.group(3):
            if m.group(3) in own:
                out.append('&%s;' % m.group(3))
        else:
            out.append('<%s xml:id="%s">' % (m.group(1), attribute('xml:id', m.group(2)) or ''))
    return out


def with_ids(text):
    """The elements of a chapter that have an ID, but its index terms."""
    out = []
    for m in re.finditer(r'<([A-Za-z][\w.:-]*)\b([^<>]*?)/?>', text):
        name = attribute('xml:id', m.group(2))
        if name is not None and m.group(1) != 'indexterm':
            out.append('<%s xml:id="%s">' % (m.group(1), name))
    return out


def listings(text):
    """The listings and screens of a chapter, as they are written."""
    return [m.group(0) for m in re.finditer(r'<(programlisting|screen)\b[^>]*(?<!/)>.*?</\1\s*>', text, re.S)]


def short(listing):
    line = ' '.join(listing.split())
    return line if len(line) < 90 else line[:80].rstrip() + ' ...'


def names(text):
    """What a chapter marks up as a name of the sources: each once. (One
    with a <replaceable> in it has words in it, and they are translated.)"""
    out = set()
    for m in re.finditer(r'<(%s)\b([^>]*?)(?<!/)>(.*?)</\1\s*>' % '|'.join(NAMES), text, re.S):
        if '<replaceable' not in m.group(3):
            role = attribute('role', m.group(2))
            out.add('<%s%s>%s' % (m.group(1), ' role="%s"' % role if role else '', ' '.join(re.sub(r'<[^>]+>', '', m.group(3)).split())))
    return out


def references(text):
    """Where the references and links of a chapter lead: each place once."""
    return {'%s of <%s>' % (at, m.group(1)) for m in re.finditer(r'<(xref|link|olink)\b([^>]*)>', text)
            for at in [attribute('linkend', m.group(2)) or attribute('xlink:href', m.group(2)) or attribute('targetptr', m.group(2)) or '']}


def apart(ours, theirs, limit=6):
    """What only one of two sets has."""
    said = []
    for some, what in ((ours - theirs, 'lacks'), (theirs - ours, 'has, and English has not,')):
        if some:
            said.append('%s %s%s' % (what, ', '.join(sorted(some)[:limit]), ' and %d more' % (len(some) - limit) if len(some) > limit else ''))
    return '; '.join(said)


def first_difference(ours, theirs):
    for at, (a, b) in enumerate(zip(ours, theirs)):
        if a != b:
            return 'at %d: %s in English, %s here' % (at + 1, a, b)
    if len(ours) > len(theirs):
        return 'lacks %s (and %d more)' % (ours[len(theirs)], len(ours) - len(theirs) - 1) if len(ours) - len(theirs) > 1 else 'lacks %s' % ours[len(theirs)]
    return 'has %s, which English has not' % theirs[len(ours)]


def held(language, failed):
    """One language against the English set; how many chapters were held."""
    said = lambda path, text: failed.append('%s: %s' % (path, text))
    document = 'scaly-book.%s.xml' % language
    english = text_of(os.path.join(BOOK, 'scaly-book.xml'))
    other = text_of(os.path.join(BOOK, document))
    root = re.search(r'<set\b([^>]*)>', other)
    if root is None:
        said(document, 'is no set')
        return 0
    lang = attribute('xml:lang', root.group(1)) or ''
    if lang.lower().replace('_', '-').split('-')[0] != language:
        said(document, 'its set says xml:lang="%s", and it is the set in "%s"' % (lang, language))
    ours = [(m.group(1), m.group(2) if m.group(2) is not None else m.group(3)) for m in ENTITY.finditer(english)]
    theirs = [(m.group(1), m.group(2) if m.group(2) is not None else m.group(3)) for m in ENTITY.finditer(other)]
    if [name for name, _ in ours] != [name for name, _ in theirs]:
        said(document, 'its entities are not those of the English set, in its order: ' + first_difference(['&%s;' % n for n, _ in ours], ['&%s;' % n for n, _ in theirs]))
    files = dict(ours)
    for name, file in theirs:
        if name in files:
            directory, base = os.path.split(files[name])
            want = '%s/%s/%s' % (directory, language, base)
            if file != want:
                said(document, 'the entity %s names %s, and the chapter of that name in "%s" is %s' % (name, file, language, want))
    if skeleton(english) != skeleton(other):
        said(document, 'the set is not made as the English one: ' + first_difference(skeleton(english), skeleton(other)))

    chapters = 0
    for name, file in ours:
        directory, base = os.path.split(file)
        there = os.path.join(directory, language, base)
        if not os.path.isfile(os.path.join(BOOK, file)):
            continue
        if not os.path.isfile(os.path.join(BOOK, there)):
            said(there, 'is not there, and %s is' % file)
            continue
        chapters += 1
        a, b = text_of(os.path.join(BOOK, file)), text_of(os.path.join(BOOK, there))
        if with_ids(a) != with_ids(b):
            said(there, 'the elements with an ID are not those of %s: %s' % (file, first_difference(with_ids(a), with_ids(b))))
        if listings(a) != listings(b):
            said(there, 'the listings are not those of %s: %s' % (file, first_difference([short(x) for x in listings(a)], [short(x) for x in listings(b)])
                                                                  if [short(x) for x in listings(a)] != [short(x) for x in listings(b)] else 'one differs behind its beginning, '
                                                                  + next(short(x) for x, y in zip(listings(a), listings(b)) if x != y)))
        if references(a) != references(b):
            said(there, 'its references do not lead where those of %s do: %s' % (file, apart(references(a), references(b))))
        if names(a) != names(b):
            said(there, 'the names it marks up are not those of %s: %s' % (file, apart(names(a), names(b))))
    known = {os.path.basename(file) for _, file in ours}
    for path in sorted(glob.glob(os.path.join(BOOK, 'scaly', 'chapters', language, '*.xml'))):
        if os.path.basename(path) not in known:
            said(os.path.relpath(path, BOOK), 'is a chapter of no entity of the English set')
    return chapters


def main():
    asked = sys.argv[1:]
    if any(a.startswith('-') for a in asked):
        sys.stderr.write(__doc__)
        return 2
    there = sorted(re.match(r'scaly-book\.([a-z]+)\.xml$', os.path.basename(path)).group(1)
                   for path in glob.glob(os.path.join(BOOK, 'scaly-book.*.xml'))
                   if re.match(r'scaly-book\.([a-z]+)\.xml$', os.path.basename(path)))
    failed = []
    for language in asked:
        if language not in there:
            failed.append('scaly-book.%s.xml: there is no set in "%s"' % (language, language))
    languages = [language for language in (asked or there) if language in there]
    if not languages and not failed:
        print('languages: no set beside the English one (scaly-book.<language>.xml): nothing to hold')
        return 0
    chapters = {language: held(language, failed) for language in languages}
    for line in failed:
        print(line)
    if failed:
        print('languages: FAIL -- %d' % len(failed))
        return 1
    print('languages: ' + '; '.join('"%s" is the English set chapter by chapter (%d chapters): the same entities, IDs, listings, references and names' % (
        language, chapters[language]) for language in languages))
    return 0


if __name__ == '__main__':
    sys.exit(main())
