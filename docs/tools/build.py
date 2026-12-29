#!/usr/bin/env python3
"""build.py --check -- The Scaly Book held against its files, the pages the
site has had, and the sources, without an engine.

The chapters of the set docs/scaly-book.xml are written by hand, or by
./mkp (scaly/generated-*.xml, scaly/grammar.xml: the tests and the grammar
written as DocBook); none is made from a template, so there is nothing
for this script to build, and without --check it says so. --check holds:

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
  names.py     what the Developer's Guide marks up as a name of the
               sources is one (the script beside this one)
  languages.py a set in another language is the English one chapter by
               chapter (the script beside this one)

What fails is said a line each and the status is 1. Only the standard
library."""
import glob
import os
import re
import subprocess
import sys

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
    if args:
        sys.stderr.write(__doc__)
        return 2
    print('build: no chapter of this set is made from a template: nothing to build (--check holds the set; ./mkp writes the generated chapters)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
