#!/usr/bin/env python3
"""docs/handbooks.py -- the handbooks of a project on its page of the portal.

  handbooks.py block <name> <website/name> <pages> <set.xml> [<language> <set.xml>]...
  handbooks.py place <website/name>
  handbooks.py pdfs <website>

block   writes into <website/name>/index.html, between the two comments
        that mark the place, a card for every book of the set: its title
        and subtitle and the first paragraph of its abstract, as the set's
        document says them; its pages, its index (the page the book's
        first page names in its contents) and its PDF with the number of
        its pages and its size, as they lie in the directory <pages>
        (website/dazy/book for dazy, website/lang for Scaly: the links
        of the cards lead there from the project's page). A set in
        another language is a second line in every card, with what lies
        under <pages>/<language>/. Nothing of
        a card is typed: docs/books.sh calls this when it has set the
        books, so a size, a count of pages and a language are those of
        what was built.

        The place is marked in the page by

            <!-- handbooks: written by docs/books.sh -->
            <!-- /handbooks -->

        each once. A page without them is left alone, and that is said and
        fails: a project gets its handbooks onto its page by getting the
        two comments there.

        What it expects of a set, which is what tools/set.sh of the
        project's set writes: a book of the set has an xml:id that
        begins with "book-"; book-<x> is the page <pages>/book-<x>.html
        (or .htm, where the pages are named so) and the file
        <pages>/<name>-<x>.pdf; the set's first page is
        <pages>/index.html; another language has the same names under
        <pages>/<language>/.

place   says whether the page has that place, and nothing else: asked
        before the books are set.

pdfs    reads every page under <website> and says each PDF a link of the
        site names that is not there. docs/deploy.sh asks this before it
        sends anything: the PDFs of the handbooks are not in the
        repository, and a synchronisation without them would take them
        off the site.

Status 0, or 1 with what is wrong on the standard error.
"""
import html
import os
import re
import sys
from xml.parsers import expat

BEGIN = '<!-- handbooks: written by docs/books.sh -->'
END = '<!-- /handbooks -->'
DOCBOOK = 'http://docbook.org/ns/docbook'
XML = 'http://www.w3.org/XML/1998/namespace'

# What a card says besides what the books say themselves, in the language
# of the books it leads to.
WORDS = {
    'en': {'name': 'English', 'read': 'Read it here', 'pdf': 'PDF', 'pages': '%d pages',
           'index': 'Index', 'all': 'All of them, with their contents', 'point': '.'},
    'de': {'name': 'Deutsch', 'read': 'Hier lesen', 'pdf': 'PDF', 'pages': '%d Seiten',
           'index': 'Stichwortverzeichnis', 'all': 'Alle, mit ihrem Inhalt', 'point': ','},
}


def fail(text):
    sys.exit('handbooks.py: ' + text)


class Node:
    def __init__(self, name, attributes):
        self.name, self.attributes, self.children = name, attributes, []

    def child(self, name):
        for c in self.children:
            if isinstance(c, Node) and c.name == name:
                return c
        return None

    def all(self, name):
        return [c for c in self.children if isinstance(c, Node) and c.name == name]

    def text(self):
        said = ''.join(c if isinstance(c, str) else c.text() for c in self.children)
        return ' '.join(said.split())


def read(path):
    """The set's document as a tree. Its chapters are entities with files
    of their own and are passed over: what is asked is in the document."""
    parser = expat.ParserCreate(namespace_separator=' ')
    parser.SetParamEntityParsing(expat.XML_PARAM_ENTITY_PARSING_NEVER)
    parser.ExternalEntityRefHandler = lambda *a: 1
    root = Node('', {})
    open_ones = [root]

    def name_of(said):
        space, _, local = said.rpartition(' ')
        return local if space == DOCBOOK else ('xml:' + local if space == XML else said)

    def begin(name, attributes):
        node = Node(name_of(name), {name_of(k): v for k, v in attributes.items()})
        open_ones[-1].children.append(node)
        open_ones.append(node)

    parser.StartElementHandler = begin
    parser.EndElementHandler = lambda name: open_ones.pop()
    parser.CharacterDataHandler = lambda text: open_ones[-1].children.append(text)
    try:
        with open(path, 'rb') as file:
            parser.ParseFile(file)
    except (OSError, expat.ExpatError) as error:
        fail('%s is not read: %s' % (path, error))
    return root.children[0]


def books_of(path):
    """What a set says of itself and of its books, in their order."""
    the_set = read(path)
    if the_set.name != 'set':
        fail('%s is a %s, not a set of books' % (path, the_set.name))
    info = the_set.child('info') or the_set
    title = info.child('title')
    books = []
    for book in the_set.all('book'):
        ident = book.attributes.get('xml:id', '')
        if not ident.startswith('book-') or not ident[5:]:
            fail('%s: a book of the set has the ID "%s", and a book is found by an ID that begins with "book-"' % (path, ident))
        about = book.child('info') or book
        heading = about.child('title')
        if heading is None or not heading.text():
            fail('%s: the book %s has no title' % (path, ident))
        subtitle = about.child('subtitle')
        abstract = about.child('abstract')
        first = abstract.child('para') if abstract is not None else None
        books.append({
            'id': ident[5:],
            'title': heading.text(),
            'subtitle': subtitle.text() if subtitle is not None else '',
            'what': first.text() if first is not None else '',
        })
    if not books:
        fail('%s has no book' % path)
    return {'title': title.text() if title is not None else '', 'books': books}


def pages_of(path):
    """How many pages a PDF has: its objects of that type (the page tree's
    own is /Pages)."""
    with open(path, 'rb') as file:
        data = file.read()
    if not data.startswith(b'%PDF-'):
        fail('%s is no PDF' % path)
    return len(re.findall(rb'/Type\s*/Page(?![s\w])', data))


def index_of(path):
    """The page of a book's index, as the book's first page names it in
    its contents; nothing where the book has none."""
    with open(path, encoding='utf-8') as file:
        found = re.search(r'<li class="index"><a href="([^"#]+)"', file.read())
    return html.unescape(found.group(1)) if found else ''


def size_of(path, point):
    size = os.path.getsize(path)
    if size >= 1000 * 1000:
        return ('%.1f MB' % (size / 1e6)).replace('.', point)
    return '%d kB' % max(1, round(size / 1000))


def place(site):
    """The project's page and its text, which has the place once."""
    page = os.path.join(site, 'index.html')
    try:
        with open(page, encoding='utf-8', newline='') as file:
            text = file.read()
    except OSError as error:
        fail('%s is not read: %s' % (page, error))
    if text.count(BEGIN) != 1 or text.count(END) != 1 or text.index(BEGIN) > text.index(END):
        fail('%s has no place for the handbooks: the comment %s and behind it %s, each once' % (page, BEGIN, END))
    return page, text


def block(name, site, pages, sets):
    page, text = place(site)
    # the way from the project's page to the directory of the books' pages
    way = os.path.relpath(pages, site).replace(os.sep, '/')

    said = [(language, books_of(path)) for language, path in sets]
    first = said[0][1]
    for language, other in said[1:]:
        if [b['id'] for b in other['books']] != [b['id'] for b in first['books']]:
            fail('the set in "%s" has other books than the first: %s, not %s'
                 % (language, ' '.join(b['id'] for b in other['books']), ' '.join(b['id'] for b in first['books'])))

    def there(language, file):
        """The address of a file of the books from the project's page, and
        where it lies; it must lie there."""
        address = way + '/' + ('' if language == said[0][0] else language + '/') + file
        path = os.path.normpath(os.path.join(site, *address.split('/')))
        if not os.path.isfile(path) or not os.path.getsize(path):
            fail('%s is not there' % path)
        return address, path

    def home_of(language, book):
        """The first page of a book: book-<x>.html, or book-<x>.htm where
        the pages of the set are named so."""
        for ending in ('.html', '.htm'):
            file = 'book-%s%s' % (book, ending)
            if os.path.isfile(os.path.normpath(os.path.join(site, *(way + '/' + ('' if language == said[0][0] else language + '/') + file).split('/')))):
                return there(language, file)
        return there(language, 'book-%s.html' % book)

    several = len(said) > 1
    e = html.escape
    indent = re.search(r'(?m)^([ \t]*)' + re.escape(BEGIN), text)
    pad = indent.group(1) if indent else ''
    lines = ['<div class="handbooks">']
    for n, book in enumerate(first['books']):
        lines.append('    <article class="handbook">')
        home, _ = home_of(said[0][0], book['id'])
        lines.append('        <h3><a href="%s">%s</a></h3>' % (e(home), e(book['title'])))
        if book['subtitle']:
            lines.append('        <p class="handbook-sub">%s</p>' % e(book['subtitle']))
        if book['what']:
            lines.append('        <p>%s</p>' % e(book['what']))
        lines.append('        <ul class="handbook-forms">')
        for language, the_set in said:
            words = WORDS.get(language, WORDS['en'])
            mine = the_set['books'][n]
            read_at, read_file = home_of(language, mine['id'])
            pdf_at, pdf = there(language, '%s-%s.pdf' % (name, mine['id']))
            foreign = '' if language == said[0][0] else ' lang="%s"' % e(language)
            to = '' if language == said[0][0] else ' hreflang="%s"' % e(language)
            row = '            <li%s>' % foreign
            if several:
                row += '<span class="handbook-language">%s</span>' % e(WORDS.get(language, {'name': language})['name'])
                if mine['title'] != book['title']:
                    row += '<span class="handbook-title">%s</span>' % e(mine['title'])
            row += '<span class="handbook-get"><a class="tag" href="%s"%s>%s</a>' % (e(read_at), to, e(words['read']))
            index = index_of(read_file)
            if index:
                index_at, _ = there(language, index)
                row += '<a class="tag" href="%s"%s>%s</a>' % (e(index_at), to, e(words['index']))
            row += '<span class="handbook-pdf"><a class="tag" href="%s"%s>%s</a>' % (e(pdf_at), to, e(words['pdf']))
            row += '<span class="handbook-size">%s, %s</span></span></span>' % (e(words['pages'] % pages_of(pdf)), size_of(pdf, words['point']))
            lines.append(row + '</li>')
        lines.append('        </ul>')
        lines.append('    </article>')
    lines.append('</div>')
    all_of = []
    for language, the_set in said:
        words = WORDS.get(language, WORDS['en'])
        at, _ = there(language, 'index.html')
        to = '' if language == said[0][0] else ' lang="%s" hreflang="%s"' % (e(language), e(language))
        all_of.append('<a class="tag" href="%s"%s>%s</a>' % (e(at[:-len('index.html')]), to, e(words['all'])))
    lines.append('<p class="handbooks-all">%s</p>' % ''.join(all_of))

    end_of_line = '\r\n' if '\r\n' in text else '\n'
    made = end_of_line.join([BEGIN] + [pad + line for line in lines] + [pad + END])
    begin, end = text.index(BEGIN), text.index(END) + len(END)
    new = text[:begin] + made + text[end:]
    if new != text:
        with open(page, 'w', encoding='utf-8', newline='') as file:
            file.write(new)
    print('handbooks.py: %s -- %s' % (os.path.join(os.path.basename(site), 'index.html'), '; '.join(
        '%s (%s)' % (', '.join(b['title'] for b in the_set['books']), language) for language, the_set in said)))


LINK = re.compile(r'''<a\s[^>]*?href\s*=\s*["']([^"'#?]+\.pdf)(?:[#?][^"']*)?["']''', re.I)


def pdfs(site):
    """Every PDF a page of the site links to, held against the files."""
    site = os.path.abspath(site)
    missing = {}
    for directory, _, files in os.walk(site):
        for file in files:
            if not file.endswith(('.html', '.htm')):
                continue
            path = os.path.join(directory, file)
            with open(path, encoding='utf-8', errors='replace') as page:
                text = page.read()
            for address in LINK.findall(text):
                if address.startswith('https://scaly.io/'):
                    to = os.path.join(site, *address[len('https://scaly.io/'):].split('/'))
                elif re.match(r'[a-zA-Z][a-zA-Z0-9+.-]*:|//', address):
                    continue
                elif address.startswith('/'):
                    to = os.path.join(site, *address[1:].split('/'))
                else:
                    to = os.path.normpath(os.path.join(directory, *address.split('/')))
                if not os.path.isfile(to) or not os.path.getsize(to):
                    missing.setdefault(os.path.relpath(to, site), os.path.relpath(path, site))
    for to in sorted(missing):
        print('handbooks.py: %s is not there, and %s leads to it' % (to, missing[to]), file=sys.stderr)
    return 1 if missing else 0


def main(arguments):
    if len(arguments) == 2 and arguments[0] == 'pdfs':
        return pdfs(arguments[1])
    if len(arguments) == 2 and arguments[0] == 'place':
        place(os.path.abspath(arguments[1]))
        return 0
    if len(arguments) >= 5 and arguments[0] == 'block' and len(arguments) % 2 == 1:
        name, site, pages = arguments[1], arguments[2], arguments[3]
        sets = [('en', arguments[4])] + [(arguments[i], arguments[i + 1]) for i in range(5, len(arguments), 2)]
        block(name, os.path.abspath(site), os.path.abspath(pages), sets)
        return 0
    sys.stderr.write(__doc__.split('\n\n')[1] + '\n')
    return 2


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
