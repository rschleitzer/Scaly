# The dazy stylesheets for DocBook

DSSSL stylesheets for DocBook 5.2.1 as `../dazy.dtd` declares it, written
for dazzle and for an editor that works on the page: a book, an article, or
any element of DocBook by itself, set to a PDF and to the pages the editor
shows. They are written new -- no rule is taken from another stylesheet --
and are MIT: the text of the licence is the file `LICENSE` of the outfit,
in the directory above this one.

    cd <where the document is>
    SP_ENCODING=utf-8 dazzle -t pdf -o book.pdf -d <here>/dazy.dsl <here>/../xml.dcl book.xml

The SGML declaration for XML is named as a file before the document, not in
a catalogue: a catalogue's `SGMLDECL` is applied to the stylesheet too,
which is SGML and not XML -- that of a catalogue given with `-c`, and that
of a file named `catalog` beside the stylesheet. The outfit's catalogue
names none.

The same documents become pages of HTML with `html.dsl`, the other side of
the same stylesheets -- see "HTML" below:

    SP_ENCODING=utf-8 dazzle -t sgml-html -V '(define %html-dir% "site")' -d <here>/html.dsl <here>/../xml.dcl book.xml

This is the core: what a technical book uses. What is not here stands at
the end.

They ask the engine for what a book is set with -- blocks kept on a page,
frames and shades, columns, pages counted through the chapters, a page said
once in a line of the index, words parted by the patterns of a language, a
long name broken at its own places --
and a dazzle of 2026-12-24 or newer does it (the names: one of
2026-12-25; the pictures copied beside the pages of HTML: one that has
the flow object `file-copy`). An older one sets the same
documents without a word and without those: what it does then is said with
each below, and under "With an older engine".

## The files

Two specifications: `dazy` in `dazy.dsl`, for pages, and `html` in
`html.dsl`, for HTML. The files by subject are entities of them. What both
must say alike is in files BOTH read -- it is written once:

| file of both | what is in it |
| --- | --- |
| `param.dsl` | every parameter of the pages, and those both sides read, with what each means |
| `lib.dsl` | small procedures on nodes, strings and lengths; colours |
| `names.dsl` | three lists made from the document type by `names.py`: the elements that take text, those declared empty, those that stand in a line |
| `text.dsl`, `text-en.dsl`, `text-de.dsl` | the words the stylesheets write, by language |
| `labels.dsl` | titles, numbers, labels: what an element is called and counted as |
| `numbers.dsl` | what is counted in the text: footnotes, the items of a list, questions, the entries of a bibliography, the lines of a listing and the marks beside them |
| `structure.dsl` | what a document is made of, asked and not set: what stands on the front and on the back of a title page, as lists; whether there are contents; what stands in a line; the columns and spans of a table; the file of a picture; the parts of a name; the signs of a synopsis |
| `references.dsl` | what a cross reference says: by the kind of its target, by `xrefstyle`, by a template |
| `filing.dsl` | the index terms of a document as entries in their order: merged by their text, sorted by letters |

Where the two sides differ in the middle of such a file, the file calls a
procedure each side defines for itself: the page a reference names
(`reference-page`: the number of a page, and nothing in HTML), how the
title in a reference is marked (`reference-posture`), whether an address
is said in a footnote (`links-noted?`).

The files of the pages alone, read by `dazy.dsl` in this order:

| file | what is in it |
| --- | --- |
| `pages.dsl` | page sequences, heads and feet, the `root` rule |
| `titlepage.dsl` | the title pages: what stands on the front and on the back of each, as lists |
| `book.dsl` | sets, books, parts, components; what an `info` holds |
| `contents.dsl` | the table of contents, the lists of titles, `toc` |
| `sections.dsl` | every `title`, by what it is the title of; sections |
| `blocks.dsl` | paragraphs, admonitions, formal objects, quotations, footnotes |
| `lists.dsl` | lists with marks, lists of terms, procedures, questions, glossaries |
| `verbatim.dsl` | listings and whatever keeps its lines; line numbers, callouts |
| `tables.dsl` | CALS tables and HTML tables |
| `inlines.dsl` | what stands in a line |
| `people.dsl` | the names of persons, affiliations, addresses |
| `links.dsl` | links and cross references |
| `media.dsl` | pictures |
| `math.dsl` | equations; MathML with the engine's flow objects for mathematics |
| `messages.dsl` | the messages a program gives |
| `synopses.dsl` | command, function and class synopses; EBNF |
| `index.dsl` | an index made of the index terms of the document |
| `apparatus.dsl` | bibliographies, an index written out, reference pages |
| `others.dsl` | the `default` rule, for an element a document type of one's own adds |

The files of HTML alone, read by `html.dsl`:

| file | what is in it |
| --- | --- |
| `html-param.dsl` | the parameters only HTML has |
| `html-lib.dsl` | how an element of HTML is written; the names of pages and of places in them; the address of one from another |
| `html-pages.dsl` | a page: its head, the way to the pages around it, its foot; the footnotes at its end; the `root` rule, which writes the style sheet, the script and the file of the search beside the pages |
| `html-book.dsl` | sets, books, parts, components, sections and their headings; title matter; the contents of a book and of a page |
| `html-blocks.dsl` | paragraphs, admonitions, formal objects, quotations, index terms; lists, procedures, questions, glossaries |
| `html-verbatim.dsl` | listings, line numbers, callouts |
| `html-code.dsl` | the words of a listing in colours: how each language is read |
| `html-tables.dsl` | CALS tables as tables of HTML; tables in the HTML model passed on |
| `html-inlines.dsl` | what stands in a line; links and cross references |
| `html-media.dsl` | pictures, video and audio, and their copies beside the pages; equations; MathML passed on |
| `html-index.dsl` | the index page made of the index terms; the box of the search and the file it reads |
| `html-more.dsl` | synopses, messages, bibliographies, reference pages; the `default` rule |
| `dazy.css` | the look of the pages: the style sheet the stylesheets write beside them |
| `dazy-search.js` | the script of the search, written beside them too |

`scaly.dsl` and `standard.dsl` are two stylesheets OVER the main one, as
examples: the look of a book about a programming language, and the look of
an international standard.

## A stylesheet of one's own

A stylesheet over this one names `dazy.dsl` as an entity, uses its
specification, and says again what it wants otherwise:

    <!DOCTYPE style-sheet PUBLIC "-//James Clark//DTD DSSSL Style Sheet//EN" [
    <!ENTITY dazy.dsl SYSTEM "dazy.dsl" CDATA DSSSL>
    ]>
    <style-sheet>
    <style-specification use="dazy">
    <style-specification-body>

    (define %bf-size% 11pt)                       ; a parameter
    (define (admonition-word nd) ...)             ; a procedure of the stylesheet
    (element sidebar ...)                         ; a rule

    </style-specification-body>
    </style-specification>
    <external-specification id="dazy" document="dazy.dsl">
    </style-sheet>

Three things can be said again: a parameter (`param.dsl` lists them), a
procedure (each file says what its procedures make), and a rule. For one
run a parameter is given on the command line: `-V "(define %two-side% #t)"`.

Some procedures are there to be said again -- **places for what is one's
own**, called where a book usually wants something more, so that the rule
around the place need not be copied and a later version of the outfit
still reaches the pages. They stand among the parameters, with a `$`
before and behind their names:

| procedure | is handed | and gives |
| --- | --- | --- |
| `($admon-graphic$)`, `($admon-graphic-width$)` | the admonition | the file of its picture, and how wide it is (print and HTML) |
| `($linenumber-space$)` | -- | what stands between the number of a line and the line |
| `($html-under-title$)` | the set, book or article | what stands under its title matter on its first page of HTML, above the contents (a line that leads to the PDF) |
| `($html-page-top$)` | the element of the page | what stands at the head of every page of HTML, behind the way to the pages around it (a link, a button) |
| `($html-picture$)` | the `imagedata`, the address of its file from the page, the text that stands for it, its width and height as the value of a `style` | the picture in the page: an `img` as it comes, an `object` for a drawing that loads a font of its own |

Other names a stylesheet over the outfit is known to say again, and which
therefore keep what they take: `label-of` (an element: its label),
`page?` (an element: has it a page of HTML of its own), `page-file` (an
element: the name of its page's file), `page-top` (an element: the head
of its page), `division` (the rule of a set and a book).

## How the rules are made, and why

They are made for a page that is edited.

- **Every element that takes text makes its own paragraph or its own piece
  of a line, in its own rule.** A title is set by the rule for `title`,
  which asks what it is the title of; the mark of a list item is set by the
  item's first paragraph, in the paragraph's rule. So every character on a
  page is the document's where it stands, and an element without content
  has a place: a title that is empty yet, a new item behind its bullet.
- **An element that holds paragraphs makes none itself.** A line the
  stylesheet writes -- the word over a note, the heading of the contents,
  the mark of an item that begins with a listing -- is made in a mode, with
  the element it belongs to processed there (`lib.dsl` says why; the modes
  are `word`, `heading`, `mark-alone`, `contents-heading`, `contents-line`,
  `titles-heading`, `titles-line`, `line-numbers`, `line-marks`,
  `index-made`, `link-note`, `verso-again`). A stylesheet over this one that writes
  a line of its own does the same; `scaly.dsl` and `standard.dsl` show it.
- **Nothing the document type takes stops the engine.** A reference to
  nothing is set as `???`, a picture without a file as nothing, an unknown
  language as the default one. Each of the 412 elements has a rule of its
  own; an element a document type of one's own adds goes to the `default`
  rule, which sets it by what the document type says of it -- a piece of a
  line, a paragraph, or a group of what it holds.
- **Numbers come from where an element stands**, never from a walk over the
  document: the number of a chapter, of a section in its section, of a
  figure in its chapter. A part counts within its book as a chapter
  does: in a set of books every book begins at Part I.
- **A set of books is one document and may be a file for each book.**
  Set as it is, a set is its title page and book behind book. With
  `%set-book%` -- the `xml:id` of one of its books, given for the run:
  `-V '(define %set-book% "guide")'` -- that book is set by itself, its
  title page, its contents, its pages, its index, numbered as in the
  set; so a set of three books is three runs and three files, and every
  reference between the books is still checked by the parser. A
  reference that leads into ANOTHER book says the book, and behind a
  number the title: "Chapter 2, "Tides", in *The Coast*" where it says
  "Chapter 2" in its own book (`%xref-other-book%`; the words are those
  of the language, `xref-other-book`) -- every book has its Chapter 1.
  In the file of one book such a reference is text and no link: there is
  no page it could lead to. An ID that no book of the document has stops
  the engine. The pages of HTML are always those of the whole set, and
  say the book in such a reference too.
- **The page number of a line of the contents stays with its dots**: a
  title that fills its measure does not put the number alone at the left
  of the next line -- its last word goes there, with the dots and the
  number at the right edge (a space no line is broken at; the lists of
  figures and tables the same).
- **A table and an example have their titles where the document has
  them**, over them; a figure has its title under it, as a caption
  (`%figure-title-after%`, `%table-title-after%`, `%example-title-after%`).
  Under it, the places of the page are not in the order of the document:
  whoever edits finds the place behind the picture above the title.
- **An equation is one line, its formula and its number, and a caption
  stands under that line**: the caption's paragraphs are set as
  paragraphs, at the left edge (they were set inside the line of the
  formula, in the middle, with the number alone on a line behind them).
- **What is in a document for whoever writes it has a switch each**:
  `%show-comments%` for a `remark` and `%show-annotations%` for an
  `annotation` (both `#t`: what a page does not show cannot be edited on
  it), `%show-indexterms%` for an `indexterm` (`#f`: a document looks as it
  always did). An index term that is shown stands where it is in the
  text, small, in a colour of its own (`%indexterm-color-rgb%`), between
  single angle marks: what it is filed under (`primary, secondary,
  tertiary; see ...; see also ...`), three dots behind it where it begins
  a range, three dots and the term of the beginning again where it ends
  one, and behind an `@` the elements its `zone` names. Each part is a
  piece of that line by its own rule and has its place, empty too; an
  index term between two paragraphs is a line of its own. A document that
  goes out sets all three `#f`.
- **A sequence of pages whose end is open ends with a place that leaves
  no ink** (`pages-end`: a paragraph of no height with a rule of no size
  in its line): the engine says where an empty element stands when the
  next thing is put on the page, and makes a page only for what has a
  place on one. A rule on a line of its own would do the same and is DRAWN
  by the engine though it has no length -- a speck at the end of every
  chapter. And it is made ONLY where an element without content has
  nothing set behind it (`open-end?` in `pages.dsl`): it stands behind the
  room the last block asks for under itself, and where that room did not
  fit on the page it stood alone on the next -- a page of a head and a
  number at the end of a chapter.
- **A title page is lists.** `(book-titlepage-recto-elements)` names what
  stands on the front of a book's title page, `(book-titlepage-verso-elements)`
  what stands on its back, and so for `set`, `part`, `reference` and
  `article` -- the names of 1.79, with the elements of DocBook 5 in them
  (`orgname` and `org` where `corpauthor` was). What both lists name --
  the title, the authors -- has its place on the front and is said again
  on the back, small; what neither names is set on the back too
  (`%titlepage-shows-rest%`), so nothing written into an `info` is on no
  page; each element is set by its own rule, in the order of the document
  or in that of the list (`%titlepage-in-info-order%`). A stylesheet over
  this one defines a list again.
- **A footnote stands at the foot of the page it is called on**
  (`bop-footnotes`; with an engine that has `page-footnote`, a dazzle of
  2026-12-24 or newer -- an older one sets what the footnote holds where
  it is called, and wants `bop-footnotes` `#f`): the engine puts a rule
  over the first of a page and takes what does not fit to the foot of the
  next. The group around a footnote says every characteristic of its text
  anew -- it would have the indent, the face, the weight and the colour of
  the place that calls it else --, and where a text is shown again (the
  contents, the head of a page) a footnote in it is nothing. `#f`: behind
  its chapter, among the notes. With `%footnote-ulinks%` the address of a
  link is a footnote too.
- **The lines of a listing have numbers, and the areas of a callout their
  marks, in columns of their own beside it.** A stylesheet cannot go
  through a listing line by line -- its text is the document's and stays
  one paragraph --, so the numbers and the marks are a table of one row
  with the listing in the middle. A row that no page holds is divided by
  the engine, the numbers staying beside their lines
  (`%linenumber-max-lines%` is `#f`; a number there sets a longer listing
  without them).
- **A line of a listing that is longer than the text is wide is broken
  where the text ends** (`%verbatim-wrap%`, `lines: 'asis-wrap`), with a
  sign at the end of the line that was broken (`%verbatim-wrap-char%`)
  and what is left of it standing in by two characters
  (`%verbatim-wrap-indent%`): a line that ends where the document ends
  it has neither, so the two are told apart. The sign is a not sign
  (U+00AC): every font has it, the standard fonts of a PDF too, and no
  language of a listing writes it -- a backslash is what a shell takes
  for a line that goes on and would be read as part of anything else, an
  arrow that turns back (`#\U-21A9`) is in few typewriter faces and comes
  from whatever other font the engine finds on the machine. `#f`: no
  sign. A `screen`, a `programlisting`, a `synopsis`, a `literallayout`
  and the `...info` of a synopsis are set so; a listing with numbers or
  marks beside it is NOT broken -- those stand at the lines of the
  document, and a stylesheet does not know which line was broken.
- **An index that holds no entries is made of the index terms**
  (`index.dsl`): every term of the book a line under what it is filed
  under, with the number of its page, which leads there; a range from
  where it begins to its end, `see` and `see also`, a letter over each
  group. The order is that of an alphabet the stylesheet writes down (the
  engine compares texts only by a language a stylesheet defines): by the
  letters and digits of a term, whatever signs stand in it or before it
  -- `-a` under A, `%bf-size%` under B, `color:` beside `color`
  (`%index-file-by-letters%`; `#f` files a term that begins with a sign
  among the signs, before the digits) --, a letter with a mark behind the
  plain one, small before capital. Terms are ONE line only where their
  text is the same: `-a` and `-A`, `Enter` and `enter()` are two, side by
  side, and so are two terms that say the same `sortas`. **What marks a
  term up is set in the index as it is in the text**: an identifier
  written `<primary><function>attribute-string</function></primary>` --
  a `parameter`, an `option`, a `literal`, a `tag`, a `filename` -- stands
  in the typewriter face, a `keycap` as a key, and what is written beside
  the markup (`<function>element</function> (flow object class)`) in the
  face of the text. The markup is not looked at when terms are filed and
  merged: the same text with and without it is one line, set with the
  markup of the first of its terms that has any. Over what begins
  with a digit stands "Numbers", and "Symbols" over what has neither
  letter nor digit. The number of a page is the engine's to set and not a
  stylesheet's to look at: the stylesheet writes the number of every term,
  and the engine leaves out the one that says the page before it in its
  line again, with what stands between the two (`page-number-once?:`) --
  a term that stands twice on a page has its page once, and a range on
  one page is that page. Two things are kept together: a word that has
  lines under it is not the last line of its column or page with those
  lines on the next (it goes with the first of them, as a letter goes
  with its first entry -- and a column then ends a line or two early);
  and the first page number of a line is not parted from the end of its
  term, nor "see" from what it names (a space no line is broken at) -- a
  long name is broken at one of its hyphens instead, with the number
  behind its last part.
- **An index stands in two columns under its heading**
  (`%index-columns%`, `%index-column-sep%`; `column-set:` on the group of
  its lines, so the heading goes across the page), an index written out in
  the document as one made of the terms. The columns are of one height on
  its last page (`%index-balance-columns%`), and the first heading has no
  room over it: both columns begin at one height under the title. An
  index that stands in a flow of pages -- a book set as one flow
  (`%component-pages%` `#f`), an article -- begins a page
  (`%index-new-page%`): an engine before the one of 2026-12-25 that keeps
  a heading with the columns behind it kept it only with a block, and the
  heading stood alone at the foot of a page; with the newer engine `#f`
  lets the index run on in its flow. In an
  index of
  ONE column the word of an entry can be said again where its lines go on,
  on the next page (`%index-repeat-primary%`): the entry is a table then
  and its word the head, which the engine sets again -- not in columns,
  where a table that is divided goes to the next page and not to the next
  column.
- **The head of a table has the line of the table's frame over it as its
  own**: the engine sets the head again on every page the table goes on
  to, and the cells of the head's first row ask for the line over them. (A
  dazzle of 2026-12-24 draws the frame's line there itself, and one under
  the last row of a page: the cells' line is then the same line at the
  same place, and it is what an older engine has.)
- **A reference says what it is told to** (`xrefstyle`): `select: label
  title page` for pieces with a comma between them (`label`, `labelname`,
  `labelnumber`, `title`, `quotedtitle`, `page`, `Page`, `pageabbrev`),
  `template: see %t (%n), p. %p` for a text with its places filled. An
  `xreflabel` of the target is said as it stands.
- **What belongs together stays on one page.** A heading and the title
  of a formal object stay with what follows them (`keep-with-next?:`), a
  figure with its title is not divided, a reference page that is shorter
  than a page stands on one (`%refentry-keep%`).
  **A paragraph that ends with a colon stays with the listing, the list,
  the figure, the table or the example it announces** (`%lead-in-colon%`),
  and so does one before a formula. The engine takes ALL of a paragraph
  that is kept to the next page, so the rule is by the colon and not for
  every paragraph before a listing: `%lead-in-max-length%` (off) adds
  those of no more characters than it says, whatever they end with.
  **A listing is divided so that at least `%verbatim-min-lines%` lines
  stand at the foot of the page and at the head of the next**
  (`orphan-count:`, `widow-count:`; 3), so one of fewer than twice as many
  is not divided at all. `%verbatim-keep-lines%` (off) keeps every listing
  of up to so many lines on one page (`keep: 'page`), which leaves more
  room at the feet of pages. Measured with two books, of 535 and of 224
  pages: with the colon and three lines they are 535 and 223 pages, a
  paragraph that ends with a colon is the last line of 8 pages and of
  none where it was of 63 and of 14, and fewer pages are less than half
  full (22 and 17; 24 and 19); with the colon and every listing of up to
  ten lines kept they were 539 and 225. A listing with numbers or marks
  beside it is the row of a table: the paragraph before it stays with
  the first part of that row where it is divided.
- **The pages of the text begin at 1 and go on through the chapters**
  (`%page-numbers-begin-with-text%`): the title page begins at i, the
  first chapter -- or the page of the first part -- says that its pages
  begin anew, and the engine goes on counting behind it. `#f`: a page
  says its place in the book, 5 behind iv. `%page-number-restart%` begins
  every chapter at 1 -- every component that is numbered 1, 2, 3: a
  preface goes on behind the pages before it, so no two pages before the
  text have one number.
- **Text in columns** (`%page-n-columns%`, `%page-column-sep%`,
  `%page-balance-columns?%`; `%titlepage-n-columns%` for a title page):
  the engine fills the columns of a page one after the other, with the
  head, the foot and the footnotes across them. The contents and the
  lists of titles stay in one column, and a picture is no wider than its
  column.
- **A shade and a frame are a box** (`(make box display?: #t ...)`):
  `%shade-verbatim%` lays a shade behind every listing, one with numbers
  or marks beside it too (`%shade-verbatim-color-rgb%`), `%sidebar-frame%` and `%admon-frame%`
  put a frame around a sidebar and around a note, a tip or a warning
  (`%frame-thickness%`; a warning's is twice as thick). What is in a box
  stands in from its edge by its OWN indents and spaces
  (`%frame-margin%`); the engine draws frame and shade from page to page.
  All three are off as they come.
- **Words are parted where a line ends, by the patterns of a language**
  (`%hyphenation%`, off as it comes). The language is the `xml:lang` of
  the document, and of every element that says another: a paragraph, a
  section, a list, a quotation, a formal object, a note, and an element
  in a line (`language:` and `country:`, from `en`, `en-US`, `de_AT`).
  The engine reads the patterns from the directories the environment
  variable `DAZZLE_HYPHENATION` names: `hyph-<language>-<country>.pat.txt`
  where there is one, else `hyph-<language>.pat.txt`, with
  `hyph-<language>.hyp.txt` for exceptions -- the text files of TeX's
  hyph-utf8, in small letters (`hyph-en-us.pat.txt`, `hyph-fr.pat.txt`; one
  that has a longer name there, as the German `hyph-de-1996.pat.txt`, is
  laid as `hyph-de.pat.txt`).
  NO pattern file comes with the stylesheets or with the engine: each has
  a licence of its own. A language without a file is set whole, without a
  word about it. A listing is never parted.

      DAZZLE_HYPHENATION=$HOME/hyphenation dazzle -t pdf -o book.pdf \
          -V '(define %hyphenation% #t)' -d <here>/dazy.dsl <here>/../xml.dcl book.xml

- **A long name in a line of text is broken at its own places, with
  nothing put in** (`%name-wrap%`, on as it comes). A name is what the
  typewriter face sets -- a file, an option, a function, a parameter, a
  tag, an address of mail --, a `command`, and an address written out (a
  link without text, the address behind a link's text with
  `%show-ulinks%`, the address in a footnote with `%footnote-ulinks%`). A
  line may end BEHIND a hyphen, an underscore, a slash or a colon of it
  (`%name-wrap-after%`) and BEFORE a point (`%name-wrap-before%`: a point
  at the end of a line would be read as the end of a sentence), between
  letters or digits alone -- not behind the hyphens of `--fonts`, not
  between the digits of `0.2.38` --, and nothing is put in: a hyphen put
  into a name would be read as one of its characters. At least five
  letters or digits stand before such a place and five behind it
  (`%name-wrap-min%`), so a short name -- `book.xml`, `dazy.dsl`, `-t`,
  `line-height` -- is never parted and goes to the next line whole; where
  a column is too narrow even for that (a cell of a table), a place with
  fewer is still taken before the name is parted by force. A name wider
  than its line that has no place there is parted where the line ends,
  and the line says so with a sign at its end, the not sign as in a
  listing (`%name-wrap-char%`): a name that goes on is told from one that
  ends. No name runs over the edge. In the index the line of a long name
  is broken the same way. A listing keeps its lines and has its own
  parameters (`%verbatim-wrap%`); a name in it is not broken at its
  places. `%name-wrap%` `#f`: a name is a word like another -- it goes to
  the next line whole, is broken behind a hyphen between two letters as
  any word is, and one wider than its line is parted where the line ends
  with nothing said.

  Measured on two books (232 and 546 pages) with the minimum at 4, 5 and
  6: without any of it 57 and 319 lines end in a name, behind a hyphen
  alone, with pieces like `ed-` and `%bf-` left on a line, and 11 and 12
  lines of a paragraph are more than 15 % short of their measure because a
  name went to the next line whole. At 5 it is 63 and 283 lines, no piece
  under five letters but in cells of tables too narrow for a name, 5 and 8
  short lines; at 4, 77 and 324 lines with pieces of four letters
  (`%page-`), 3 and 5 short lines; at 6, 50 and 253 lines, 5 and 10 short
  ones, and `tools/` is no piece any more.
- **An option with its argument is asked to stay in one line**
  (`%name-keep-blanks%`): `<option>-t pdf</option>`, and a `command`
  with a blank in it, are one thing to a reader, and a line that ends
  at the blank parts them. The stylesheets say the standard's
  characteristic for it in the sequence of such a name
  (`inhibit-line-breaks?:`) -- the text stays the document's, so a
  space no line is broken at cannot be written in its place. A dazzle
  of 2026-12-25 that lays out one page sequence for a key holds the
  blank, unless the thing is wider than its line; an older one takes
  the characteristic and does nothing, and a line of the printed page
  may still end at such a blank (see "With an older engine"). The
  pages of HTML hold the blank themselves.
- **A command in a line of the index is a name like the others**: heavy
  in the text, in the index it is in the typewriter face -- heavy there is
  the page that defines, and a heavy word beside it would read as one
  more. A name marked up as `code` and one marked up as `literal` are set
  alike everywhere.
- **With an older engine** (before 2026-12-24) the same stylesheets set
  the same documents, and nothing is said: a listing is divided where the
  page ends and a heading or a paragraph with a colon may be the last of
  its page, a frame is not
  drawn and a shade lies behind each paragraph by itself, there is one
  column, the pages behind the first chapter count on from where they are
  in the book only with `%page-numbers-begin-with-text%` `#f` (with `#t`
  the first chapter begins at 1 and the next at its place in the book),
  a page is said as often as terms stand on it, no word is parted, and a
  listing with numbers or marks that is longer than a page runs off it --
  `%linenumber-max-lines%` `45` sets such a one without them. A broken
  line of a listing has no sign and goes on at the margin (such an engine
  takes `asis-wrap-char:` and `asis-wrap-indent:` and does nothing with
  them), and a paragraph is not kept with a row that is divided. One before `page-footnote` wants
  `bop-footnotes` `#f` too. An engine before 2026-12-25 takes
  `break-after-chars:`, `break-before-chars:` and `word-wrap-char:`
  without a word and does nothing with them: a name is a word -- it goes
  to the next line whole or is broken behind a hyphen between two
  letters, however short the piece (`ed-`), and one wider than its line
  is parted where the line ends without a sign. And one that knows the
  three but not the places of last resort breaks a short name behind its
  hyphen (`line-` and `height`) whatever `%name-wrap-min%` says. One
  that does nothing with `inhibit-line-breaks?:` lets a line end at the
  blank of an option written with its argument, and keeps a heading
  with a block but not with columns that begin behind it:
  `%index-new-page%` `#t`, the default, is for that one. And
  an engine that cannot lay a file beside what it writes (before the
  flow object `file-copy`, a dazzle of 2026-12-25) copies no picture
  beside the pages of HTML: the stylesheets ask it first, say nothing,
  and the pages address each picture where the document has it, as
  with `%html-copy-media%` `#f`.
- **The files are ASCII.** Other characters are written by their numbers
  (`\U-2014;`), and so are a less-than sign before `!`, `?`, `/` or a
  letter and an ampersand before a letter, in strings too: the files are
  read as SGML, and `"<!--"` in a string begins a comment.

## HTML

`html.dsl` makes of a document a directory of pages: HTML5, one style
sheet, no script a page needs to be read.

    SP_ENCODING=utf-8 dazzle -t sgml-html -V '(define %html-dir% "site")' -d <here>/html.dsl <here>/../xml.dcl book.xml

The engine is started beside the document, as for the PDF, and the pages
are written into `%html-dir%` under it, which is made (without it: where
the engine is started); nothing is written to the standard output. A
`%html-dir%` that begins with a slash is a path from the top of the file
system and is taken as it is. The output option is `-t sgml-html`, which
a dazzle of 2026-12-25 or newer has: with `-t sgml` or `-t sgml-raw` a
line end that stands right behind a start tag is written as a character
reference, and a page would have a carriage return at the head of every
paragraph that begins on a line of its own.

**The directory holds all a reader needs.** The pictures, films and
sounds the pages show are copied into it, byte for byte, each under the
path the document names it by -- `fig/plan.svg` of the document is
`fig/plan.svg` under the pages, a picture named from outside the
document's directory (`../shared/logo.png`) lies there without the
steps up (`shared/logo.png`), and all of them in a directory of their
own where one is named (`%html-media-dir%`). So the directory can be
moved, packed or sent to a server as it is. A stylesheet cannot read a
file: it asks the engine, with a flow object dazzle has for it
(`file-copy`), which reads from where the engine is started -- beside
the document, where the document's own paths lead. A picture named twice
is copied once; one of several objects that is not shown (the PDF beside
the PNG) is not copied; one with an address of its own (`https://...`)
is left where it is; and a picture that is NOT THERE is said by the
engine, once, by its name, with the pages written all the same (the
engine's exit status then says that something failed). Without that --
`%html-copy-media%` `#f`, `%html-media-base%` said, or an engine that
has no `file-copy` -- nothing is copied and a page addresses a picture
where the document has it: the way back up from `%html-dir%` and then
what the document says (`../plan.svg`), or what `%html-media-base%`
says before it (the way from the pages to the document's directory, or
an address on a server).

**What is a page.** A book is its first page -- title matter, what the
back of its title page has, the contents -- and a page for each part,
chapter, appendix, preface, glossary, bibliography, index and reference
page (`%html-page-elements%`); sections have pages of their own down to a
depth (`%html-section-page-depth%`, 0: none); a set is a first page that
names its books, and theirs; an article is one page; any other element set
by itself is one page. `%html-one-page%` makes one page of whatever the
document is. The pages of a document lie in ONE directory -- but those of
a set of books: each book has a directory of its own under that of the
set, named after the book (`%html-book-dirs%`), with the book's first
page as `index.html` there and its chapters beside it; the pages of the
set itself, the style sheet, the scripts and the pictures lie above them,
and every address goes the way between (`../dazy.css`,
`../tides/moon.html#spring`). Where sections have pages of their own,
the first section of a chapter can stay on the chapter's page
(`%html-first-section-stays%`), which is then more than a heading and a
list.

**Names.** A page is named by the `xml:id` of its element. An element
without one is named after the nearest element with an ID around it and
its place under it -- `tides-section-2` is the second section in the
element `tides`, `chapter-3-section-2` where nothing around has an ID --,
so a name stays what it is while the text elsewhere changes: only what is
added or taken away before it INSIDE that element moves it. Index terms
and footnotes are counted through the element with the ID
(`tides-indexterm-4`). The same names are the `id`s of the places links
lead to. The first page is `index.html` (`%html-root-name%`,
`%html-ext%`; `%html-root-ext%` where the first page ends otherwise than
the others, `index.html` beside `moon.htm`), and the names of the files
and of the books' directories are in small letters where that is asked
for (`%html-small-names%`; the `id`s in a page stay as they are written).
Every address the pages say is relative: they are read from a file system
and under any path of a server.

**Two books in one directory** -- the same book in two languages -- are
told apart by what stands before the ending of every name
(`%html-name-suffix%` `".de"`: `moon.de.html` beside `moon.html`,
`index.de.html`, the index page, and the file of the search
`dazy-index.de.js`): each has its pages, its index and its search, and
they share the style sheet and the script. Each is set by a run of its
own into the same directory.

**The same page in another language.** Where a document is there in
several languages -- the same IDs, so a page has the same name in each
--, every page can lead to the same page in each other one
(`%html-alternates%`: for each language what a page says it by, what
stands before the file of a page there, and the pages that are there).
The switch stands at the head of the page, behind the way to the pages
around it (`nav.languages`), a link for each language by the name the
language has in itself -- `Deutsch` on an English page, `English` on a
German one --, with `hreflang`; the head of the page names the same
address as a `link` of the kind `alternate`. A page the other language
has NOT has no switch to it: the parameter names the pages that are
there, and a document says its own with `%html-pages-list%` -- a run
that writes nothing but the file of every page, a line each --, so the
list is made by the rules the pages are made by. The languages lie in
directories of their own (`"de/"` from the English pages, `"../"` back)
or, with `%html-name-suffix%`, in one (`(list "de" "" #t ".de")`).
Without the parameter no page says anything of another language.

**Links.** A `link`, an `xref` and whatever names a `linkend` lead to the
element, on whatever page and in whatever directory it lies; a
`nonterminal` leads to the production its `def` names (the ID, with a
number sign before it or without), on the printed pages too. An `olink`
leads into another book of the same set: `targetdoc` is the ID of the
book and `targetptr` the ID of the place in it (or `targetptr` alone;
`targetdoc` alone leads to the book), and the link says its own text or
what a reference to the place says. One that names a document that is
not part of this one is what it names, and no link -- there is no
database of other documents; the printed pages do the same. A reference
or an `olink` without text that leads into another book of a set says
the book, as on the printed pages (`%xref-other-book%`).

**Around the text.** Every page has, over its text, the pages it stands
in from the first one down (`%html-trail%`), the box of the search, and
the way to the page before it, above it, the first one and the next one
-- and behind that the switch to the same page in another language,
where the document says it is there in one (`%html-alternates%`,
above); the same four as `link` elements in its head; the contents of its own
sections (`%html-page-toc-depth%`); at its foot the page before and
behind by their titles (`%html-foot-steps%`). A link at the very top
skips all of it. The way to the pages around a page is `nav.page-steps`
in the page and in the style sheet -- `steps` alone is the class of the
list of a procedure's steps (a style sheet of one's own written for
version 9 of the outfit, where the navigation was `nav.steps`, says the
new name). What stands around the text has no class that an element of
the document gets.

**What an element becomes.** The element of HTML that means it --
`section`, `article`, `aside` for an admonition and a sidebar, `figure`
with `figcaption` for a figure, an example and an equation, `table` with
`caption`, `thead`, `tbody`, `pre` and `code` for a listing, `ul`, `ol`,
`dl`, `blockquote`, `details` for a history of revisions, `em`, `strong`,
`code`, `kbd`, `var`, `cite`, `sub`, `sup`, `a` -- with the name of the DocBook element as its `class`
and `role` beside it, `xml:lang` as `lang`. No table lays anything out
and no element says how it looks, but what the document itself says: the
width of a column or a picture, the alignment of a cell, the columns of a
simple list, the sign or the start of a list.

Numbers, labels, the lines of the contents, the lists of titles, what a
reference says, title matter in its order and the index in its order are
what the pages have -- the same files work them out. A reference says no
page number (`%p` of a template is nothing). A footnote is called by its
number, stands at the end of its page, and each leads to the other; that
of a table stands under the table. A listing with line numbers or with
the marks of callouts has them in a column beside it, outside what is
selected and copied. A CALS table is in a box of its own that scrolls
where the table is wider than the text; a table in the HTML model is
passed on. A picture is an `img` whose file lies with the pages (above),
with the text of its `textobject` or `alt` as its `alt`; a `mediaobject`
without a picture a browser shows is its text. MathML is written as MathML, which browsers
set (`%html-mathml%`). `%show-comments%`, `%show-annotations%` and
`%show-indexterms%` mean what they mean on the pages.

**The words of a listing in colours.** A `programlisting` that says its
language (`language="dsssl"`) has its comments, strings, keywords and
numbers -- of markup its tags, attributes and references, what opens a
declaration or a processing instruction, and in those the
pseudo-attributes of an instruction (`<?ed element="note"?>`), the
strings of a declaration and its words behind a number sign
(`#PCDATA`) -- each in a `span` with a class of one letter, and the style sheet
gives each its colour, light and dark, legible on the listing's ground
(`%html-code-colors%`). The stylesheets read DSSSL and Scheme, XML,
HTML and SGML, the shell, Python, JavaScript and TypeScript, JSON, C and
its kin, Scaly, SQL, CSS (`%html-code-languages%` in `html-code.dsl`: a
line for each, a stylesheet of one's own adds one); they know no
grammar, only what begins a comment, what quotes a string and which
words are the language's. The text is cut into pieces and not changed:
a page read without its elements has the listing character for
character. A listing without a language, or in one that has no line,
is its text, with `language-...` as the class of its `code`. THE
PRINTED PAGES HAVE NO COLOURS: there the text of a listing is the
document's where it stands -- it is edited there --, and a stylesheet
that cut it into coloured pieces would write it anew as its own.

**A long name ends its line where the printed page ends it.** What the
typewriter face sets, a `command` and an address written out have a
`wbr` -- the leave to end a line, and nothing else -- at each place the
rule of the pages gives them: behind `-`, `_`, `/`, `:`
(`%name-wrap-after%`), before a point (`%name-wrap-before%`), between
letters or digits, not between two digits, with five letters or digits
of the word on either side (`%name-wrap-min%`); `%name-wrap%` `#f`: none.
A browser ends a line behind EVERY hyphen by itself, that of `-t` and
of `line-height` too: where the rule gives no place behind a hyphen or
a slash, the character is held together with the one behind it, so a
short name goes to the next line whole. A blank in an `option` or a
`command` is held to what stands beside it the same way: `-t pdf` stays
in one line (`%name-keep-blanks%`). Nothing is put INTO a name: what is
copied from a page is the name. Titles, the lines of the contents and
of the index, and what the box of the search shows have the same
places; a listing has none. What a browser cannot say: a name that is
still wider than its line -- in a narrow cell -- is broken where the
line ends, with no sign that it goes on, and a place with fewer letters
on a side is not taken first.

**The look.** `dazy.css` is written beside the pages
(`%html-css-file%`): a column of text of a readable measure in the fonts
of the reader's system, light or dark as the system is
(`prefers-color-scheme`), the contents of a page beside the text where
the window is wide and under its heading where it is not, one column on a
narrow screen, the place a link led to marked (`:target`), listings and
tables that scroll in their own box, a long name that no place serves
broken where its line ends -- no page is wider than a phone's screen
(390 px) for a name, and a table is not wider than its page for the
names in its cells --, and rules for paper. Nothing is
fetched from anywhere. A style sheet of one's own is named in addition or
instead (`%html-css-more%`, `%html-css-file%` `#f`), a script with
`%html-script-more%` -- by its address from the directory of the pages:
a page in the directory of a book says the way up before it.

**The index, and the search.** A document with an `index` (or
`setindex`) has it as a page made of its index terms, filed exactly as the
printed one is: a line of letters at its head, the entries under their
letters, and for each place of a term the title of the section or chapter
it stands in, as a link to the term itself -- a range leads to its
beginning, the preferred place stands first and strong, `see` and `see
also` lead to the entry they name. An index of a set says the book of each
place. What marks a term up is the element of HTML it is in the text -- an
identifier `code`, a key `kbd`, with the DocBook name as the class --, in
the line of the index and in what the search shows; terms are merged by
their text alone, as on the pages.

A document that has index terms and NO `index` element has no index
page as it comes, as the printed pages have no index then. Named
(`%html-generated-index%` `"genindex"`), the page is made: every term of
the document filed on it, the last page of the document -- the page
before it leads on to it, every page names it as its index --, and in a
document of one page its last section.

Every page has a box that searches that index (`%html-search%`): the
first letters typed show at once the entries that match, with the lines
under them and their places. An entry whose word BEGINS with what was
typed comes first, then one in which a word begins with it -- in its own
text or in a line under it --, then one that has it anywhere; within each
the order of the index. What is typed is compared as the index is filed:
capitals are not told apart, a letter with a mark is the plain one, and
the signs before a term are passed over, so `show` finds
`%show-indexterms%` -- but a sign that is typed counts, and `-t` finds
`-t` and not every word with a t. What is typed is looked for in the
plain text of an entry, markup or not -- `attr` finds
`attribute-string`, and the words beside an identifier are looked through
too --, and what is found is shown with its identifiers in the typewriter
face: the file says for each entry which stretch of its text is marked
up, and as what. An entry that refers to another shows
the places of that one. Under the entries stand the titles of chapters
and sections that match, with their numbers (`%html-search-titles%`); a
document without index terms has the box for its titles alone, and none
with that switched off. The keys: `/` goes to the box, the arrows through
what is shown, Enter to the place, Escape closes; it is a combobox to a
screen reader, and says how much was found.

**In a set of books** the file of the search is one for the set, and
the box of a page knows the book it is a page of. What was found in the
book that is read stands first -- its entries with their places in that
book, its titles --, as in a book by itself; what was found in each
other book stands behind it under that book's title, which leads to the
book: three entries and three titles of each at most
(`%html-search-other-books%`), and how many there are more. So the
titles of a large book do not bury what the reader's own book has, and
a line says its book by where it stands. On a page of the set itself
every book stands under its title.

The index a page of a set leads to is its own book's. A book that has an
`index` has it named in the head of each of its pages (`link
rel="index"`) and in the place of the box -- the link a reader without
scripts has, and what the box offers while nothing is typed. A book
without one leads to the `setindex` of its set, where the set has one,
and to no index else: the index of another book is not this page's, and
the box is then a link to the first page. The first page of a set
without a `setindex` names the index of each of its books in its head,
each with the title of its book.

The entries are in a file the stylesheets write beside the pages
(`%html-search-data%`): a script that sets one variable, read when the
box is first used and not before -- so it works from a file system, where
a page may fetch nothing. `%html-search-script%` is the script, some five
hundred lines, with no library. Without scripts the box is a link to the
index page.

A stylesheet of one's own over `html.dsl` is written as one over
`dazy.dsl` is (below), with `html` for `dazy`.

## Generated text

The words are in `text-en.dsl` and `text-de.dsl` (written for these
stylesheets); another language is another such file, a list of pairs, and a
line in `words-of`. The language of an element is the nearest `xml:lang`
above it, its first two letters; one that has no file is set in
`%default-language%`. A template says how a label or a reference reads:
`("label-chapter" "Chapter %n")`, `("xref-section" "Section %n")`. The
first word of a language is its own name (`"language-name"`: `Deutsch`),
which the switch between the languages of a document says in HTML.

The index is filed for both alike (`filing.dsl`): a letter with a mark as
its plain letter and under that letter's heading, the plain one first
where nothing else tells two entries apart, and the German sharp s as two
s (`%index-doubled%`) -- which is the order of a German dictionary, and
changes nothing in a text without such letters.

## Parameters

`param.dsl` holds every parameter with a comment over it that says what it
does. The names of the DocBook DSSSL Stylesheets 1.79 are kept where the
meaning is the same, so a customisation written for those reads mostly as
it did.

**Here, with the old name and meaning:**

- *pages:* `%paper-type%` `%page-width%` `%page-height%` `%left-margin%`
  `%right-margin%` `%top-margin%` `%bottom-margin%` `%header-margin%`
  `%footer-margin%` `%two-side%` `%page-number-restart%`
  `%article-page-number-restart%` `%chap-app-running-heads%`
  `%chap-app-running-head-autolabel%` `%page-n-columns%`
  `%titlepage-n-columns%` `%page-column-sep%` `%page-balance-columns?%`
- *type:* `%body-font-family%` `%title-font-family%` `%mono-font-family%`
  `%admon-font-family%` `%guilabel-font-family%`
  `%refentry-name-font-family%` `%visual-acuity%` `%bf-size%`
  `%line-spacing-factor%` `%min-leading%` `%hsize-bump-factor%`
  `%smaller-size-factor%` `%footnote-size-factor%` `%verbatim-size-factor%`
  `%ss-size-factor%` `%ss-shift-factor%` `%default-quadding%`
  `%hyphenation%`
- *spacing and indents:* `%para-sep%` `%block-sep%` `%para-indent%`
  `%para-indent-firstpara%` `%body-start-indent%`
  `%blockquote-start-indent%` `%blockquote-end-indent%`
  `%epigraph-start-indent%` `%epigraph-end-indent%`
- *headings and titles:* `%head-before-factor%` `%head-after-factor%`
  `%division-title-quadding%` `%division-subtitle-quadding%`
  `%component-title-quadding%` `%component-subtitle-quadding%`
  `%article-title-quadding%` `%article-subtitle-quadding%`
  `%section-title-quadding%` `%section-subtitle-quadding%`
  `%formal-object-title-font-weight%` `%table-title-font-weight%`
  `%default-title-end-punct%` `%content-title-end-punct%`
- *labels and numbers:* `%chapter-autolabel%` `%section-autolabel%`
  `%label-preface-sections%` `%qanda-inherit-numeration%`
  `%default-simplesect-level%`
- *title pages:* `%generate-set-titlepage%` `%generate-book-titlepage%`
  `%generate-part-titlepage%` `%generate-reference-titlepage%`
  `%generate-article-titlepage%`
  `%generate-article-titlepage-on-separate-page%`
  `%generate-partintro-on-titlepage%` `%titlepage-in-info-order%`
  `%author-othername-in-middle%` `%honorific-punctuation%`, and the lists
  `(set-titlepage-recto-elements)` `(set-titlepage-verso-elements)`
  `(book-titlepage-recto-elements)` `(book-titlepage-verso-elements)`
  `(part-titlepage-recto-elements)` `(part-titlepage-verso-elements)`
  `(reference-titlepage-recto-elements)`
  `(reference-titlepage-verso-elements)`
  `(article-titlepage-recto-elements)` `(article-titlepage-verso-elements)`
  in `titlepage.dsl`
- *contents:* `%generate-set-toc%` `%generate-book-toc%`
  `%generate-part-toc%` `%generate-part-toc-on-titlepage%`
  `%generate-reference-toc%` `%generate-reference-toc-on-titlepage%`
  `%generate-article-toc%` `%generate-article-toc-on-titlepage%`
  `%generate-heading-level%`
- *formal objects:* `%figure-rules%` `%table-rules%` `%example-rules%`
  `%equation-rules%` `%informalfigure-rules%` `%informaltable-rules%`
  `%informalexample-rules%` `%informalequation-rules%`
  `%object-rule-thickness%`
- *lists:* `%simplelist-column-width%`
  `%may-format-variablelist-as-table%`
  `%always-format-variablelist-as-table%`
  `%default-variablelist-termlength%`
- *listings:* `%verbatim-default-width%` `%number-programlisting-lines%`
  `%number-screen-lines%` `%number-synopsis-lines%`
  `%number-funcsynopsisinfo-lines%` `%number-literallayout-lines%`
  `%number-address-lines%` `%linenumber-mod%` `%linenumber-length%`
  `%linenumber-padchar%` `($linenumber-space$)`
  `%indent-programlisting-lines%` `%indent-screen-lines%`
  `%indent-synopsis-lines%` `%indent-funcsynopsisinfo-lines%`
  `%indent-literallayout-lines%` `%indent-address-lines%` (the lines are
  moved in by the width of the string; the string itself is not written
  before each) `%callout-fancy-bug%`
- *synopses and reference pages:* `%funcsynopsis-style%`
  `%kr-funcsynopsis-indent%` `%funcsynopsis-decoration%`
  `%refentry-generate-name%` `%refentry-new-page%` `%refentry-keep%`
  `%refentry-xref-italic%` `%refentry-xref-manvolnum%`
- *bibliographies and glossaries:* `biblio-filter-used` `biblio-number`
  `biblio-xref-title` `firstterm-bold`
- *footnotes, links, language, pictures:* `bop-footnotes`
  `%footnote-ulinks%` `%show-ulinks%` `%default-language%`
  `%gentext-language%` `%graphic-default-extension%`
  `%graphic-extensions%`
- *admonitions:* `%admon-graphics%` `%admon-graphics-path%`
  `%admon-graphics-extension%` `($admon-graphic$)`
  `($admon-graphic-width$)` (no pictures come with the stylesheets: the
  path names where one's own are, a file for each kind of admonition by
  its name)
- *what is for whoever writes:* `%show-comments%`

**Other defaults than 1.79:** the paper is A4 (was US letter), the text
10.5pt (10pt), the margins 25 mm and 28 mm at the foot, sections are
numbered (`%section-autolabel%` `#t`), the monospaced face is Courier New,
the title of a figure stands under it (1.79 as it was released has every
title over its object: the list of `($object-titles-after$)` is empty
there), a footnote stands at the foot of its page (`bop-footnotes` `#t`;
1.79 `#f`, and at the foot only with its backend for TeX), a title page is
in the order of the document (`%titlepage-in-info-order%` `#t`), no least
room between lines is asked (`%min-leading%` `#f`; 2pt), the mark of a
callout is a number in parentheses (`%callout-fancy-bug%` `#f`: few fonts
have the circles), an admonition has no picture by default as there, a
listing is not divided with fewer than three lines on a page
(`%verbatim-min-lines%`; 1.79 divides anywhere), and a paragraph that ends
with a colon stays with what it announces (`%lead-in-colon%`).

**New, or under another name:**

| 1.79 | here |
| --- | --- |
| `($generate-book-lot-list$)` | `%generate-book-lot-list%`, a list of names |
| `(toc-depth nd)` | `%toc-section-depth%` |
| `($object-titles-after$)` | `%figure-title-after%`, `%table-title-after%`, `%example-title-after%` |
| `%block-start-indent%` | `%admon-indent%`, `%list-indent%`, `%term-indent%` |
| `%body-width%` | `%text-width%` |
| the templates of the localisation | `%component-label-with-name%` (`#f` for "3" in place of "Chapter 3"), `%label-title-sep%`, `%formal-number-sep%`, `%formal-number-by-component%` |
| a rule of one's own | `%link-color-rgb%`, `%equation-autolabel%`, `%footnote-number-restarts%`, `%component-pages%` (`#f` makes the body one flow, a chapter beginning where the one before it ends) |
| `%show-comments%` for `remark` alone | `%show-annotations%`, `%show-indexterms%`, `%indexterm-color-rgb%` beside it |
| what is in `info` and on no list of a title page is set nowhere | `%titlepage-shows-rest%` (`#t`: on the back of the title page) |
| a long line of a listing runs over the margin | `%verbatim-wrap%` (`#t`: it is broken), `%verbatim-wrap-char%`, `%verbatim-wrap-indent%` |
| a long name is a word like another | `%name-wrap%` (`#t`: it is broken at its own places), `%name-wrap-after%`, `%name-wrap-before%`, `%name-wrap-min%`, `%name-wrap-char%`; `%name-keep-blanks%` |
| no index is made (a script makes one of the HTML) | `%index-file-by-letters%`, for the index made of the index terms |
| the pages begin anew at the first chapter, always | `%page-numbers-begin-with-text%` (`#t`: i, ii before the text, then 1, 2, 3 through the chapters) |
| the index in two columns, always | `%index-columns%`, `%index-column-sep%`, `%index-balance-columns%`, `%index-repeat-primary%`, `%index-new-page%` |
| a paragraph kept with the formula behind it | `%lead-in-colon%`, `%lead-in-max-length%`: with a listing, a list, a figure, a table, an example too |
| a listing divided wherever the page ends | `%verbatim-min-lines%`, `%verbatim-keep-lines%` |
| `%shade-verbatim%` of the HTML stylesheets | `%shade-verbatim%` for pages, with `%shade-verbatim-color-rgb%` |
| a sidebar and an admonition between lines or bare | `%sidebar-frame%`, `%admon-frame%`, `%frame-thickness%`, `%frame-margin%` |
| a set is one file, and a reference says in every book what it says in its own | `%set-book%` (one book of a set by itself), `%xref-other-book%` |
| -- | `%math-font-family%`, `%graphic-max-height%`, `%linenumber-max-lines%`, `%table-frame-default%`, `%table-rule-thickness%`, `%table-cell-margin%` |

**Not here, and why:**

| parameter of 1.79 | why not |
| --- | --- |
| `tex-backend` `mif-backend` `rtf-backend` `default-backend` `(print-backend)` | the stylesheets are written for one engine and branch for none |
| `%writing-mode%` | the engine sets from left to right |
| `formal-object-float` | the engine has no floats |
| `%callout-default-col%` | the marks of the areas stand in a column of their own beside the listing, not in its lines |
| `($table-element-list$)` | a table is made of what the document has, by the rules for its parts |
| `%olink-outline-ext%` | an `olink` leads into another book of the same set and nowhere else: there is no database of other documents |
| `biblio-citation-check` | a stylesheet for a page that is edited does not complain of a citation without an entry |
| `image-library` `image-library-filename` | nothing in the print stylesheets of 1.79 uses them either |
| `admon-graphic-default-extension` | one name for it: `%admon-graphics-extension%` |
| `%programlisting-size-factor%` | one name for it: `%verbatim-size-factor%` |

**Of HTML alone** (`html-param.dsl`):

- *pages:* `%html-one-page%` `%html-page-elements%`
  `%html-section-page-depth%` `%html-first-section-stays%`
  `%html-book-dirs%` `%html-small-names%` `%html-root-name%`
  `%html-ext%` `%html-root-ext%` `%html-name-suffix%` `%html-dir%`
- *pictures:* `%html-copy-media%` `%html-media-dir%` `%html-media-base%`
- *around the text:* `%html-page-toc-depth%` `%html-trail%`
  `%html-foot-steps%` `%html-foot-text%`
- *the same pages in other languages:* `%html-alternates%`
  `%html-pages-list%`
- *places for what is one's own:* `($html-under-title$)`
  `($html-page-top$)` `($html-picture$)`
- *the look:* `%html-css-file%` `%html-css-more%` `%html-script-more%`
  `%html-code-colors%`
- *the index and the search:* `%html-search%` `%html-search-titles%`
  `%html-search-script%` `%html-search-data%` `%html-search-entries%`
  `%html-search-titles-shown%` `%html-search-other-books%`
  `%html-generated-index%` `%html-index-places%`
- *mathematics:* `%html-mathml%`

HTML reads of `param.dsl` what means the same there: the numbering and
the labels, what a title page has and in which order
(`%generate-book-titlepage%` and the lists), the contents and the lists of
titles (`%generate-book-toc%`, `%toc-section-depth%`,
`%generate-book-lot-list%`), where a title stands (`%figure-title-after%`
...), the numbers of lines (`%linenumber-mod%`, `%linenumber-length%`),
how the index is filed (`%index-file-by-letters%`), where a line may end
in a long name (`%name-wrap%` and its parameters, `%name-keep-blanks%`),
the switches for what is in a document for whoever writes it,
`%default-language%`. A margin, a
font, a size, a colour, what stays on one page: those are the pages', and
in HTML the style sheet says them.

## What is not here

- **In HTML:** a search of the whole TEXT (the box searches the index
  and the titles: the text of a book is a file ten times the size and
  another ranking); the pages of a document OTHER than a set in more
  than one directory; a page number in a reference; a sign at the end
  of a line that ends in a name by force, and a place with fewer
  letters taken before that (a browser has neither); colours for a
  listing in a language the stylesheets have no line for, and a
  language read by its grammar (a string that goes over lines is one
  only in a language of parentheses and in markup); a line of the
  contents for the index page that is made; the pages of 1.79's HTML
  stylesheets by their names (`chunk`, `html-manifest`, `%stylesheet%`:
  none of their parameters is taken over).
- **What the engine does not do yet**: colours for the words of a listing on
  the printed page (a stylesheet cannot colour a text that stays the
  document's), floats (a figure stands where it
  is written, and is not divided), margins that change sides on a page
  printed on both, a table taken from one column to the next (in columns
  a table that is divided goes on on the next page), a matrix
  (`mml:mtable` is set in a row), the degree of a root in the hook of its
  sign.
- **`olink` into another document** (it leads into a book of the same
  set; any other is its content, or the document and the place it
  names), and the named styles of `xrefstyle` (only `select:` and
  `template:`).
- **An index of anything but the alphabet the stylesheet knows.** The
  letters of the Latin alphabet with their marks are in their order; a
  term in another script is filed behind them, under its first letter, in
  the order of the document (the engine compares texts only by a language
  a stylesheet defines). And the word of an entry is not said again where
  its lines go on in the next COLUMN (in one column it is, with `%index-repeat-primary%`).
- **Patterns to part words by.** They are laid beside the engine by
  whoever sets, in a directory `DAZZLE_HYPHENATION` names.
- **MathML edited on the page.** The signs of a formula are set one by one,
  each spaced by its class; a formula comes and goes as a whole. What is
  set: `math mrow mi mn mo mtext mspace mfrac msup msub msubsup msqrt
  mroot mover munder munderover mstyle mpadded mtable mtr mtd`
  (`mphantom` is nothing).
- **Places for what describes the document**: `titleabbrev`, `alt`,
  `keyword`, `subjectterm`, `biblioid`, `refmiscinfo`, `meta` take text and
  are on no page; the parts of an `indexterm` are on one only with
  `%show-indexterms%`, and an index term in the `info` of a chapter or a
  section not then either.

## Tests

`../tests/run.sh <schema> <dazzle>` sets every document of `../tests` and a
generated document for every element the document type declares to a PDF
(none may be refused, none may make the engine say anything), holds
`names.dsl` against the document type, asks the pages of
`../tests/sheets/core.xml` what they must say (`core.py`: numbers, labels,
the lines of the contents and the pages they name, references, emphasis,
links, the outline of the PDF), and asks whether every element that takes
text has a place on the pages, empty and with a text in it (`places.py`;
once more for the parts of an index term with `%show-indexterms%`), and
whether a rule makes a paragraph for an element that holds paragraphs, or
sets a paragraph inside the line of what holds it (`paragraphs.py`: the
mark of an element says that a paragraph was made for it, and an editor
then takes the element for one paragraph with everything in it).
`switches.py` sets `switches.xml` with each switch for index terms,
annotations and remarks on and off; `more.py` sets `more.xml` -- title
pages, numbered listings, callouts, a reference page, a bibliography, an
index made of the index terms, footnotes -- as it is and with one
parameter after the other defined otherwise, and holds that the end of a
sequence of pages costs no page, and what the engine is asked for: with
the foot of the page moved line by line through a chapter, a listing of
five lines that is never divided, one of eight never with fewer than
three lines on a page, a heading and a paragraph with a colon that are
never the last of their page; a listing of ninety lines with its
numbers, divided; a long line of a listing broken with its sign and
what is left of it two characters in; a shade behind a listing, with
numbers too, and a
frame around a sidebar and a note; text, a picture and a title page in
two columns; the index in two columns that begin at one height, a page
said once in it, the word of an entry said again in one column; the
pages counted i, ii, 1, 2, 3, and a preface that goes on where every
chapter begins at 1; long names behind words of every length -- a line
ends in one only behind a hyphen, an underscore or a slash or before a
point, with five letters on either side, a short name is whole, one
without a place has the sign at the end of each of its lines, an address
written out and a command are names too, none runs over the edge, the
line of a long name in the index is broken behind its hyphens, a listing
is broken where its line ends, and each of the five parameters defined
otherwise; a command in the typewriter face in the index and heavy in
the text, `code` and `literal` alike there; an `olink` into a book of
the same set as a link that says what a reference says; a set of two
books whose references into the other book say its number, its title
and the book, and say what they said with the parameter off, and each
book of it set by itself -- the title of the set over its own, its pages
from 1, its own index, a reference into the other book text and no
link, an ID that is no book refused; words parted
in a paragraph and a phrase that say the language a pattern file written
by the test is for, and nowhere else; `stoppers.xml` is valid and full of what
a stylesheet may stumble over. The files themselves are held to be ASCII
and free of markup in their text (a name like that of the procedure that
asks whether one string is before another ends in what begins a
processing instruction), and every parameter of `param.dsl` to have its
comment over it and its name in this file. `../tests/editor.mjs` is the
editor over these stylesheets, under node: the commands of DocBook's
handles, every element of the catalogue, a footnote typed into and
clicked into at the foot of its page, and an index term written and
edited on the page with the switch on.

The HTML side, with an engine that has `-t sgml-html` (with another it is
skipped, by name): every document of `../tests`, of `looser/` and of
`sheets/`, and the generated document for every element, is set to pages
without a message, and `sheets/htmlpages.py` reads every page with a
parser -- the nesting HTML5 allows as the stylesheets write it, every `id`
once on its page, every link to a file and an `id` that are there, no
attribute that says how an element looks. It asks the pages of `core.xml`
and `more.xml` what they must say: the pages a book is divided into and
their names, the head of a page and what stands around its text, numbers,
labels and references as the printed pages say them, footnotes with links
both ways, tables, listings with numbers and marks, the parameters that
divide and name the pages otherwise, a set of books, an article in German;
and it holds the index page to the SAME order `more.py` holds the printed
index to, filed by letters and with the signs first, and identifiers
marked up in index terms to be `code` and `kbd` in the index and marked
in the file of the search (`more.py` holds the typewriter face of the
printed index), a command to be `code` there and `b` in the text. Of what
came later it asks: a set of two books in directories of their own --
what all pages share named above them, the pages around a page found
from one directory into the other, a reference and an `olink` leading
across and naming the book, the same set in one directory and as one
page --; a long name
with a `wbr` at each place of the printed page and at no other, a short
one held together, an option with its argument, an element in a name,
an address, a listing with nothing put in, the three parameters defined
otherwise; listings in six languages with each kind of word in its
class, one without a language and one in an unknown one without, an
element in a listing, and the text of each character for character
what it is without colours; an index page made for a document without
an index, filed as the page of an index element, the last page and in
an article the last section; and the pictures -- with an engine that
can copy (with another it says so, by name, and asks where a page
addresses a picture then): a bitmap of every byte there is, a drawing,
a film, in directories, one named twice, one from outside the
document's directory, each copy its file byte for byte, the one for
print beside the one a browser shows not copied, one that is not there
said once with the pages written, the directory moved and every page
read again, the pages written beside the document with the picture
left as it is, and each parameter of the copying. Every document is
set with the engine started beside it and told the directory, as a
reader of this file would. `sheets/narrow.mjs` opens
the pages of a document full of long names -- in a title, a paragraph, a
list, the cells of a table, a footnote, the index -- and those of
`core.xml` and `more.xml` in a Chrome without a window, 390 px wide
(skipped by name without one): no page is wider than its window, and no
table wider than its page. `sheets/search.mjs`
runs the script of the search under node (skipped by name without one)
against the files the stylesheets wrote: the folding, the order of what
is found, an entry found by a line under it, a sign typed, what an entry
refers to, the titles, a set, every place leading to an `id` of a
page; what was found in a set book by book, the book that is read
first; and every name of the pages laid by the script with the places
the pages gave it. `html-param.dsl` is held as `param.dsl` is, and the style sheet and
the script to be what a string of a stylesheet can hold.

`names.dsl` is made anew when the document type changes:

    python3 -I names.py ../dazy.dtd
