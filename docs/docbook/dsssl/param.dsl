;; param.dsl -- every parameter of the stylesheets.
;;
;; A stylesheet over this one defines again what it wants otherwise; for
;; one run a definition is given on the command line (-V "(define ...)").
;; The names are those of the DocBook DSSSL Stylesheets 1.79 where the
;; meaning is the same.
;;
;; Every definition has its comment over it, and the groups are divided
;; by a line of equal signs: the list of the parameters is made of this
;; file.

;; ==== Pages

;; The paper, by its name: "A3" "A4" "A5" "A6" "B5" "USletter" "USlegal"
;; "USlandscape" "A4landscape".
(define %paper-type% "A4")

;; The width of the paper; it follows from the paper's name.
(define %page-width%
  (case %paper-type%
    (("A3") 297mm) (("A4") 210mm) (("A5") 148mm) (("A6") 105mm)
    (("B5") 176mm) (("USletter") 8.5in) (("USlegal") 8.5in)
    (("USlandscape") 11in) (("A4landscape") 297mm)
    (else 210mm)))

;; The height of the paper; it follows from the paper's name.
(define %page-height%
  (case %paper-type%
    (("A3") 420mm) (("A4") 297mm) (("A5") 210mm) (("A6") 148mm)
    (("B5") 250mm) (("USletter") 11in) (("USlegal") 14in)
    (("USlandscape") 8.5in) (("A4landscape") 210mm)
    (else 297mm)))

;; The margin at the left of a page.
(define %left-margin% 25mm)

;; The margin at the right of a page.
(define %right-margin% 25mm)

;; The margin over the text.
(define %top-margin% 25mm)

;; The margin under the text.
(define %bottom-margin% 28mm)

;; How far the head of a page stands from the paper's upper edge.
(define %header-margin% 14mm)

;; How far the foot of a page stands from the paper's lower edge.
(define %footer-margin% 14mm)

;; How wide the text is: the paper less the two margins.
(define %text-width% (- %page-width% (+ %left-margin% %right-margin%)))

;; Is the book printed on both sides of the paper? Then the head and the
;; number of a page stand at its outer edge. (The margins are the same on
;; both sides.)
(define %two-side% #f)

;; Has every chapter, appendix, preface its own pages? #f: the body of a
;; book is one flow, a chapter beginning where the one before it ends, and
;; the head of a page is the book's title.
(define %component-pages% #t)

;; Do the pages of the text begin at 1, behind the pages before it that
;; are numbered i, ii, iii, and go on from chapter to chapter? #f: every
;; page has the number of its place in the book (5 behind iv) -- for an
;; engine that does not go on counting behind a sequence that began anew.
(define %page-numbers-begin-with-text% #t)

;; Do the pages of every chapter begin at 1 again? (Of what is numbered 1,
;; 2, 3: a preface goes on behind the pages before it.)
(define %page-number-restart% #f)

;; Do the pages of every article of a book begin at 1 again?
(define %article-page-number-restart% #f)

;; How many columns the text of a page has.
(define %page-n-columns% 1)

;; How many columns a title page has.
(define %titlepage-n-columns% 1)

;; The room between two columns.
(define %page-column-sep% 0.5in)

;; Are the columns of the last page of a chapter of one height? (An index
;; has its own: %index-balance-columns%.)
(define %page-balance-columns?% #f)

;; Is the title of the chapter at the head of its pages, from the second
;; on?
(define %chap-app-running-heads% #t)

;; Does that head say the chapter's number before its title ("Chapter 3.
;; Tides")?
(define %chap-app-running-head-autolabel% #t)

;; ==== Type

;; The family of the text.
(define %body-font-family% "Times New Roman")

;; The family of headings and titles.
(define %title-font-family% "Helvetica")

;; The family of listings and of everything a computer says or is told.
(define %mono-font-family% "Courier New")

;; The family of the word over an admonition and of its title.
(define %admon-font-family% %title-font-family%)

;; The family of what stands on a screen: labels, buttons, menus.
(define %guilabel-font-family% %title-font-family%)

;; The family of the names of a reference page.
(define %refentry-name-font-family% %mono-font-family%)

;; The family of mathematics set from MathML.
(define %math-font-family% "Latin Modern Math")

;; How good the reader's eyes are: "tiny" "normal" "presbyopic"
;; "large-type". The size of the text follows from it.
(define %visual-acuity% "normal")

;; The size of the text.
(define %bf-size%
  (case %visual-acuity%
    (("tiny") 8pt)
    (("normal") 10.5pt)
    (("presbyopic") 12pt)
    (("large-type") 24pt)
    (else 10.5pt)))

;; The distance from line to line, as a factor of the size.
(define %line-spacing-factor% 1.3)

;; The least room between two lines; #f for none asked.
(define %min-leading% #f)

;; Each level of heading is this much larger than the one under it.
(define %hsize-bump-factor% 1.13)

;; The size of what is set smaller -- an admonition, a legal notice -- as
;; a factor of the text's.
(define %smaller-size-factor% 0.9)

;; The size of a footnote, as a factor of the text's.
(define %footnote-size-factor% 0.9)

;; The size of a listing and of monospaced text in a line, as a factor of
;; the text around it. #f: a listing is as large as its columns allow
;; (%verbatim-default-width%).
(define %verbatim-size-factor% 0.9)

;; The size of a subscript or superscript, as a factor of its line's.
(define %ss-size-factor% 0.7)

;; How far a subscript or superscript is moved from the line, as a factor
;; of its size.
(define %ss-shift-factor% 0.35)

;; How the lines of a paragraph are set: 'start (ragged at the right)
;; 'justify 'center 'end.
(define %default-quadding% 'start)

;; Are words divided at the end of a line? By the patterns of the
;; language an element says (xml:lang), which the engine reads from the
;; directories named in DAZZLE_HYPHENATION; a language it finds no
;; patterns for is left whole.
(define %hyphenation% #f)

;; Is a long name in a line of text -- what the typewriter face sets: a
;; file, an option, a function, a parameter; a command; an address
;; written out -- broken at its own places with nothing put in, and
;; marked where a line ends in it without one? #f: a name is a word like
;; another -- it goes to the next line whole, and one wider than its
;; line is parted where the line ends, with nothing said. (A listing has
;; its own switch, %verbatim-wrap%.)
(define %name-wrap% #t)

;; The characters of a name a line may end behind. Nothing is put in: a
;; hyphen put into a name would be read as one of its characters. "":
;; none.
(define %name-wrap-after% "-_/:")

;; The characters of a name a line may end before: a point at the end of
;; a line would be read as the end of a sentence. "": none.
(define %name-wrap-before% ".")

;; So many letters or digits of a name stand at least before such a
;; place, and so many behind it: a short name ("book.xml", "dazy.dsl",
;; "-t") is never parted and goes to the next line whole.
(define %name-wrap-min% 5)

;; Does an option with its argument written in it ("-t pdf") stay in one
;; line, and a command with a blank in it: is no line ended at a blank
;; of an option or a command, unless the thing is wider than its line?
;; The pages of HTML do it. The printed page asks the engine for it
;; (inhibit-line-breaks?:): a dazzle of 2026-12-25 that lays out one
;; page sequence for a key does it, an older one takes the
;; characteristic and does nothing -- there a line may still end at
;; such a blank.
(define %name-keep-blanks% #t)

;; The sign at the end of a line that ends in a name by force -- the
;; name is wider than its line, and has no place a line may end at
;; there --: it says that the name goes on in the next line. The not
;; sign, as in a listing (%verbatim-wrap-char%). #f: no sign.
(define %name-wrap-char% #\U-00AC)

;; ==== Spacing and indents

;; The room between two paragraphs.
(define %para-sep% (/ %bf-size% 2))

;; The room around a block: a list, a table, a figure, a listing.
(define %block-sep% %bf-size%)

;; How far the first line of a paragraph is moved in.
(define %para-indent% 0pt)

;; The same for a paragraph that is the first of what it stands in.
(define %para-indent-firstpara% 0pt)

;; How far the text stands in from the left margin (headings begin at the
;; margin).
(define %body-start-indent% 0pt)

;; How far a quotation stands in at the left.
(define %blockquote-start-indent% 2em)

;; How far a quotation stands in at the right.
(define %blockquote-end-indent% 2em)

;; How far an epigraph stands in at the left.
(define %epigraph-start-indent% (* %text-width% 0.55))

;; How far an epigraph stands in at the right.
(define %epigraph-end-indent% 0pt)

;; How far the text of a list item stands in from its mark.
(define %list-indent% 1.6em)

;; How far what a term means stands in under the term.
(define %term-indent% 2em)

;; How far an admonition and an annotation stand in.
(define %admon-indent% 1.6em)

;; ==== Headings and titles

;; The room over a heading, as a factor of its size.
(define %head-before-factor% 0.9)

;; The room under a heading, as a factor of its size.
(define %head-after-factor% 0.45)

;; Where the title of a set, a book, a part stands on its title page:
;; 'start 'center 'end.
(define %division-title-quadding% 'center)

;; Where their subtitle stands.
(define %division-subtitle-quadding% 'center)

;; Where the title of a chapter, an appendix, a preface stands.
(define %component-title-quadding% 'start)

;; Where their subtitle stands.
(define %component-subtitle-quadding% 'start)

;; Where the title of an article stands.
(define %article-title-quadding% 'center)

;; Where its subtitle stands.
(define %article-subtitle-quadding% 'center)

;; Where the heading of a section stands.
(define %section-title-quadding% 'start)

;; Where its subtitle stands.
(define %section-subtitle-quadding% 'start)

;; The weight of the title of a figure, an example, an equation: 'bold
;; 'medium.
(define %formal-object-title-font-weight% 'bold)

;; The weight of the title of a table.
(define %table-title-font-weight% 'bold)

;; What stands behind a title that runs into its paragraph (a formalpara)
;; where the title does not end in a punctuation mark itself.
(define %default-title-end-punct% ".")

;; The characters such a title may end in so that nothing is put behind
;; it.
(define %content-title-end-punct% '(#\. #\! #\? #\:))

;; ==== Labels and numbers

;; Have chapters and appendices their number ("Chapter 3", "Appendix B")?
(define %chapter-autolabel% #t)

;; Have sections their number ("3.2")?
(define %section-autolabel% #t)

;; Are the sections of a preface numbered?
(define %label-preface-sections% #f)

;; Is the name of the thing in the label of a chapter and an appendix
;; ("Chapter 3")? #f: the number alone ("3").
(define %component-label-with-name% #t)

;; What stands between a label and its title.
(define %label-title-sep% ". ")

;; Are figures, tables, examples and equations numbered in their chapter
;; ("3.2")? #f: through the document ("17").
(define %formal-number-by-component% #t)

;; What stands between the chapter's number and the figure's.
(define %formal-number-sep% ".")

;; Has an equation without a title its number at the right?
(define %equation-autolabel% #t)

;; Do footnotes begin at 1 in every chapter?
(define %footnote-number-restarts% #t)

;; Does a footnote stand at the foot of the page it is called on? #f:
;; behind its chapter, among the notes.
(define bop-footnotes #t)

;; Is the address of a link said in a footnote, where the link has a text
;; that is not the address? (Only with footnotes at the foot of the page.)
(define %footnote-ulinks% #f)

;; Has a numbered question the number of its section before its own
;; ("3.2.1")?
(define %qanda-inherit-numeration% #f)

;; The level of heading a simplesect has where it stands in no section.
(define %default-simplesect-level% 4)

;; ==== A set of books

;; Of a set of books: the book that is set, by its xml:id -- its title
;; page, its contents, its pages, and nothing of the set or of its other
;; books. So one document gives a file for each of its books, each by a
;; run of its own (-V '(define %set-book% "guide")'), numbered as they
;; are in the set. A reference that leads into another book is then
;; text and no link, and what it says names the book
;; (%xref-other-book%). An ID no book has stops the engine. For the
;; printed pages alone: the pages of HTML are those of the whole set.
;; #f: the set, book behind book.
(define %set-book% #f)

;; Does a reference that leads into ANOTHER book of a set say the book,
;; and behind a number the title too -- "Chapter 2, "Tides", in The
;; Coast" where it says "Chapter 2" in its own book? Every book of a set
;; has its Chapter 1, and a reader of one has the other as another file
;; or another volume. The words are those of the language
;; ("xref-other-book"). #f: a reference says what it says in its own
;; book.
(define %xref-other-book% #t)

;; ==== Title pages

;; Has a set a title page?
(define %generate-set-titlepage% #t)

;; Has a book a title page?
(define %generate-book-titlepage% #t)

;; Has a part a title page?
(define %generate-part-titlepage% #t)

;; Has a reference a title page?
(define %generate-reference-titlepage% #t)

;; Has an article its title, its authors and its abstract at its head?
(define %generate-article-titlepage% #t)

;; Are they on a page of their own?
(define %generate-article-titlepage-on-separate-page% #f)

;; Is the introduction of a part (partintro) on its title page? #f: on the
;; page behind it.
(define %generate-partintro-on-titlepage% #t)

;; Is a title page set in the order of the document? #f: in the order of
;; the lists of what stands on it (titlepage.dsl).
(define %titlepage-in-info-order% #t)

;; Is what an info holds and no list of a title page names set on the
;; back of the title page? #f: only what the lists name is on a page.
(define %titlepage-shows-rest% #t)

;; Has the middle name of a person its place between the first name and
;; the surname? #f: behind the surname.
(define %author-othername-in-middle% #t)

;; What stands behind an honorific ("Dr") where it has no point itself.
(define %honorific-punctuation% ".")

;; ==== Contents and lists of titles

;; Has a set a table of contents?
(define %generate-set-toc% #f)

;; Has a book a table of contents?
(define %generate-book-toc% #t)

;; Has a part a table of contents?
(define %generate-part-toc% #f)

;; Is it on the part's title page? #f: on the page behind it.
(define %generate-part-toc-on-titlepage% #t)

;; Has a reference a table of contents?
(define %generate-reference-toc% #f)

;; Is it on the reference's title page?
(define %generate-reference-toc-on-titlepage% #t)

;; Has an article a table of contents?
(define %generate-article-toc% #f)

;; Is it under the article's title? #f: on a page of its own.
(define %generate-article-toc-on-titlepage% #t)

;; How deep the sections go that have a line in the contents.
(define %toc-section-depth% 2)

;; The lists of titles a book has behind its contents: names out of
;; "figure" "table" "example" "equation", in this order.
(define %generate-book-lot-list% '())

;; Are headings told to the engine with their level, for the outline of
;; the PDF?
(define %generate-heading-level% #t)

;; ==== Formal objects

;; Has a figure its title under it? #f: over it, where the document has
;; it.
(define %figure-title-after% #t)

;; Has a table its title under it?
(define %table-title-after% #f)

;; Has an example its title under it?
(define %example-title-after% #f)

;; Is there a line over and under a figure?
(define %figure-rules% #f)

;; Is there a line over and under a table?
(define %table-rules% #f)

;; Is there a line over and under an example?
(define %example-rules% #f)

;; Is there a line over and under an equation?
(define %equation-rules% #f)

;; Is there a line over and under a figure without a title?
(define %informalfigure-rules% #f)

;; Is there a line over and under a table without a title?
(define %informaltable-rules% #f)

;; Is there a line over and under an example without a title?
(define %informalexample-rules% #f)

;; Is there a line over and under an equation without a title?
(define %informalequation-rules% #f)

;; How thick those lines are.
(define %object-rule-thickness% 0.5pt)

;; ==== Lists

;; How wide the columns of a simple list set as a table are; #f: they
;; share the width of the text.
(define %simplelist-column-width% #f)

;; May a list of terms be set as a table, the terms in the first column?
;; Then one that says how long its terms are (termlength) is.
(define %may-format-variablelist-as-table% #f)

;; Is every list of terms set as a table?
(define %always-format-variablelist-as-table% #f)

;; How wide the column of the terms is where the list does not say: in
;; characters.
(define %default-variablelist-termlength% 20)

;; ==== Listings

;; The number of characters a line of a listing has room for where the
;; listing says its width, or where %verbatim-size-factor% is #f: the
;; size is chosen so that they fit.
(define %verbatim-default-width% 80)

;; Is a line of a listing that is longer than the text is wide broken
;; where the text ends, and goes on in the next line? #f: it runs over
;; the margin, and the listing is made to fit by its size
;; (%verbatim-size-factor%) or its width (%verbatim-default-width%).
(define %verbatim-wrap% #t)

;; The sign at the end of a line of a listing that was broken there: it
;; says that the next line is the same line going on. A not sign, which
;; every font has and no language of a listing writes; #\\ is what a
;; shell takes for it, #\U-21A9 an arrow that turns back (the engine
;; looks for a font that has it). #f: no sign.
(define %verbatim-wrap-char% #\U-00AC)

;; What is left of a line that was broken stands in by the width of so
;; many characters of the listing. #f: it begins where the lines begin.
(define %verbatim-wrap-indent% 2)

;; A listing of no more lines than this stands on ONE page -- where the
;; rest of a page does not hold it, it begins the next --, however a
;; longer one is divided. #f: none is kept for its length;
;; %verbatim-min-lines% says how a listing is divided, and keeps the
;; shortest whole. (The larger the number, the more room is left at the
;; feet of pages.)
(define %verbatim-keep-lines% #f)

;; Have the lines of every program listing their numbers? (One listing
;; asks for its own with linenumbering="numbered".)
(define %number-programlisting-lines% #f)

;; Have the lines of every screen their numbers?
(define %number-screen-lines% #f)

;; Have the lines of every synopsis their numbers?
(define %number-synopsis-lines% #f)

;; Have the lines of every funcsynopsisinfo their numbers?
(define %number-funcsynopsisinfo-lines% #f)

;; Have the lines of every literallayout their numbers?
(define %number-literallayout-lines% #f)

;; Have the lines of every address their numbers?
(define %number-address-lines% #f)

;; Every how many lines a number stands (the first line has one always).
(define %linenumber-mod% 5)

;; How many characters wide the numbers are.
(define %linenumber-length% 3)

;; What a number is filled up with at its left.
(define %linenumber-padchar% "\U-00A0;")

;; What stands between a line's number and the line.
(define ($linenumber-space$) (literal "\U-00A0;"))

;; Where a listing is divided, no fewer lines than this stand at the foot
;; of the page and at the head of the next -- so one of fewer than twice
;; as many is not divided at all. #f: it is divided at any line. (Of a
;; listing that is one paragraph: one with numbers or marks beside it is
;; the row of a table, divided where the page ends.)
(define %verbatim-min-lines% 3)

;; A listing of more lines than this is not numbered; #f: every one is.
;; (The numbers are a column beside the listing, a table of one row: a
;; number here is for an engine that does not divide a row no page
;; holds.)
(define %linenumber-max-lines% #f)

;; Are the lines of every program listing moved in? #f, or a string: they
;; are moved in by as many characters as it has.
(define %indent-programlisting-lines% #f)

;; Are the lines of every screen moved in? #f, or a string.
(define %indent-screen-lines% #f)

;; Are the lines of every synopsis moved in? #f, or a string.
(define %indent-synopsis-lines% #f)

;; Are the lines of every funcsynopsisinfo moved in? #f, or a string.
(define %indent-funcsynopsisinfo-lines% #f)

;; Are the lines of every literallayout moved in? #f, or a string.
(define %indent-literallayout-lines% #f)

;; Are the lines of every address moved in? #f, or a string.
(define %indent-address-lines% #f)

;; Is the mark of a callout a number in a filled circle? #f: the number in
;; parentheses. (The circles are characters few fonts have. The marks of
;; the areas of a listing stand in a column of their own at its right,
;; each at its line.)
(define %callout-fancy-bug% #f)

;; ==== Synopses and reference pages

;; How the synopsis of a function is written: 'ansi (the parameters with
;; their types between the parentheses) or 'kr (their names there, and
;; their declarations under the line).
(define %funcsynopsis-style% 'ansi)

;; How far those declarations are moved in.
(define %kr-funcsynopsis-indent% 12pt)

;; Is the name of the function bold and are the names of its parameters
;; italic?
(define %funcsynopsis-decoration% #t)

;; Has the line of a reference page's names the heading "Name" over it?
(define %refentry-generate-name% #t)

;; Does a reference page begin a new page where the chapter around it
;; goes on?
(define %refentry-new-page% #f)

;; Does a reference page stay on one page, where it is no longer than
;; one?
(define %refentry-keep% #t)

;; Is a cross-reference to a reference page set in italics?
(define %refentry-xref-italic% #f)

;; Has a cross-reference to a reference page its section of the manual
;; behind it ("ls(1)")?
(define %refentry-xref-manvolnum% #t)

;; ==== Indexes

;; How many columns an index has, under its heading.
(define %index-columns% 2)

;; The room between the columns of an index.
(define %index-column-sep% 18pt)

;; Are the columns of an index of one height on its last page?
(define %index-balance-columns% #t)

;; Does an index that stands in a flow of pages -- in a book set as one
;; flow (%component-pages% #f), in an article -- begin a page? An
;; engine before the one of 2026-12-25 that keeps a heading with the
;; columns behind it kept it only with a block: without the new page
;; the heading of an index may stand alone there at the foot of a page,
;; its columns on the next. With the newer engine #f lets the index run
;; on in its flow. (An index with pages of its own begins one in any
;; case.)
(define %index-new-page% #t)

;; Is the word of an entry of the index said again where its lines go on,
;; on the next page? Only in an index of one column (%index-columns% 1):
;; the entry is a table then, and the engine does not take a table from
;; one column to the next.
(define %index-repeat-primary% #f)

;; Is a term of an index made of the index terms filed by its letters
;; and digits, whatever signs stand before them ("-a" under A,
;; "%bf-size%" under B), and under "Symbols" only what has neither? #f: a
;; term that begins with a sign is filed among the signs, before the
;; digits and the letters.
(define %index-file-by-letters% #t)

;; ==== Bibliographies and glossaries

;; Are only those entries of a bibliography set that the document refers
;; to?
(define biblio-filter-used #f)

;; Have the entries of a bibliography numbers ("[3]")?
(define biblio-number #f)

;; Does a cross-reference to an entry of a bibliography say its title?
;; #f: its abbreviation, its number, or its ID.
(define biblio-xref-title #f)

;; Is a term that is used for the first time (firstterm) bold? #f:
;; italic.
(define firstterm-bold #f)

;; ==== Links

;; The colour of a link, as three numbers from 0 to 1 for red, green and
;; blue; #f for the colour of the text.
(define %link-color-rgb% '(0 0.25 0.55))

;; Does the address of a link stand behind its text ("text (address)")
;; where the two differ?
(define %show-ulinks% #f)

;; ==== Language

;; The language of the words the stylesheets write where the document
;; says none, and where it says one they have no words for.
(define %default-language% "en")

;; A language for those words whatever the document says; #f: what the
;; document says.
(define %gentext-language% #f)

;; ==== Pictures

;; What is put behind the name of a picture's file that does not end in
;; one of %graphic-extensions%; #f: nothing.
(define %graphic-default-extension% #f)

;; The extensions a file's name is known as a picture's by.
(define %graphic-extensions%
  '("eps" "epsf" "gif" "tif" "tiff" "jpg" "jpeg" "png" "pdf" "svg"))

;; A picture is never higher than this.
(define %graphic-max-height% 180mm)

;; ==== What stays together

;; Does a paragraph that ends with a colon stay on the page with the
;; listing, the list, the figure, the table or the example that follows
;; it?
(define %lead-in-colon% #t)

;; A paragraph of no more characters than this stays with such a thing
;; behind it too, whatever it ends with; #f: none does.
(define %lead-in-max-length% #f)

;; ==== Frames and shades

;; Has a listing a shade behind it? (1.79 has the name for HTML.)
(define %shade-verbatim% #f)

;; The colour of that shade, as three numbers from 0 to 1 for red, green
;; and blue.
(define %shade-verbatim-color-rgb% '(0.94 0.94 0.94))

;; Has a sidebar a frame around it? #f: a fine line over it and one under
;; it.
(define %sidebar-frame% #f)

;; Has an admonition -- a note, a tip, a warning -- a frame around it?
(define %admon-frame% #f)

;; How thick those frames are.
(define %frame-thickness% 0.5pt)

;; The room between a frame or the edge of a shade and what is in it.
(define %frame-margin% 4pt)

;; ==== Tables

;; Which sides of a table have a line where the table does not say
;; (frame): "all" "sides" "top" "bottom" "topbot" "none".
(define %table-frame-default% "all")

;; How thick the lines of a table are.
(define %table-rule-thickness% 0.5pt)

;; The room between a cell's edge and what is in it.
(define %table-cell-margin% 3pt)

;; ==== Admonitions

;; Has an admonition a picture at its head -- of a note, a tip, a
;; warning?
(define %admon-graphics% #f)

;; Where those pictures are, seen from the document.
(define %admon-graphics-path% "../images/")

;; What their files' names end in.
(define %admon-graphics-extension% ".svg")

;; The file of the picture for an admonition: the path, its name, the
;; extension.
(define ($admon-graphic$ #!optional (nd (current-node)))
  (string-append %admon-graphics-path% (gi nd) %admon-graphics-extension%))

;; How wide the picture of an admonition is.
(define ($admon-graphic-width$ #!optional (nd (current-node))) 0.3in)

;; ==== What is in a document for whoever writes it

;; Is a remark -- an editor's comment on the text -- set, in italics? #f
;; for a document that goes out.
(define %show-comments% #t)

;; Is an annotation -- a note on something else in the document -- set
;; where it stands, smaller and in italics? What a page does not show
;; cannot be edited on it; #f for a document that goes out.
(define %show-annotations% #t)

;; Is an index term set where it stands, small and between angle marks?
;; #f: an index term is nothing on the page.
(define %show-indexterms% #f)

;; The colour of an index term that is shown, as %link-color-rgb%.
(define %indexterm-color-rgb% '(0.45 0.2 0.6))
