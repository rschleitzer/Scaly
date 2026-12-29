#!/usr/bin/env python3
"""languages.py [language ...] -- the books in another language held against
the English ones: the same set, the same chapters, the same IDs.

The set in a language lies beside the English one, in docs/:

  scaly-book.xml                the set, in English
  scaly-book.<language>.xml     the same set in another language (de)
  scaly/chapters/<name>.xml     a chapter
  scaly/chapters/<language>/<name>.xml      the same chapter there
  scaly/<name>.xml              a chapter ./mkp writes
  scaly/<language>/<name>.xml   the same chapter there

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
              language's own: an index is made anew in each); it has as
              many listings, each saying the same language, and as many
              screens

What differs is said a line each, with its file, and the status is 1.
Only the standard library."""
import glob
import os
import re
import sys

BOOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENTITY = re.compile(r'<!ENTITY\s+([^\s%]+)\s+SYSTEM\s+(?:"([^"]*)"|\'([^\']*)\')\s*>')
COMMENT = re.compile(r'<!--.*?-->', re.S)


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
    return ['<%s%s>' % (m.group(1), ' language="%s"' % attribute('language', m.group(2)) if attribute('language', m.group(2)) else '')
            for m in re.finditer(r'<(programlisting|screen)\b([^>]*)>', text)]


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
            said(there, 'the listings are not those of %s: %s' % (file, first_difference(listings(a), listings(b))))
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
    print('languages: ' + '; '.join('"%s" is the English set chapter by chapter (%d chapters): the same entities, IDs and listings' % (
        language, chapters[language]) for language in languages))
    return 0


if __name__ == '__main__':
    sys.exit(main())
