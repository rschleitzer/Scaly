<!DOCTYPE style-sheet PUBLIC "-//James Clark//DTD DSSSL Style Sheet//EN" [
<!ENTITY param      SYSTEM "param.dsl">
<!ENTITY html-param SYSTEM "html-param.dsl">
<!ENTITY lib        SYSTEM "lib.dsl">
<!ENTITY names      SYSTEM "names.dsl">
<!ENTITY text       SYSTEM "text.dsl">
<!ENTITY text-en    SYSTEM "text-en.dsl">
<!ENTITY text-de    SYSTEM "text-de.dsl">
<!ENTITY labels     SYSTEM "labels.dsl">
<!ENTITY numbers    SYSTEM "numbers.dsl">
<!ENTITY structure  SYSTEM "structure.dsl">
<!ENTITY references SYSTEM "references.dsl">
<!ENTITY filing     SYSTEM "filing.dsl">
<!ENTITY html-lib      SYSTEM "html-lib.dsl">
<!ENTITY html-pages    SYSTEM "html-pages.dsl">
<!ENTITY html-book     SYSTEM "html-book.dsl">
<!ENTITY html-blocks   SYSTEM "html-blocks.dsl">
<!ENTITY html-verbatim SYSTEM "html-verbatim.dsl">
<!ENTITY html-code     SYSTEM "html-code.dsl">
<!ENTITY html-tables   SYSTEM "html-tables.dsl">
<!ENTITY html-inlines  SYSTEM "html-inlines.dsl">
<!ENTITY html-media    SYSTEM "html-media.dsl">
<!ENTITY html-index    SYSTEM "html-index.dsl">
<!ENTITY html-more     SYSTEM "html-more.dsl">
<!ENTITY dazy.css      SYSTEM "dazy.css">
<!ENTITY dazy-search.js SYSTEM "dazy-search.js">
]>
<!--
    html.dsl: the dazy stylesheets for DocBook, for HTML.

    A DSSSL stylesheet for documents held against docbook/dazy.dtd
    (DocBook 5.2.1), written for the SGML transformation of dazzle: a
    document becomes pages of HTML5 in one directory, with one style
    sheet, an index made of its index terms and a box on every page that
    searches it.

      SP_ENCODING=utf-8 dazzle -t sgml-html -d html.dsl xml.dcl book.xml

    It is the other side of dazy.dsl, which sets the same documents on
    pages: the two read the same parameters, count and label alike, say
    the same of a reference and file an index in the same order, because
    the files that work those out are the same files (param, lib, names,
    text, labels, numbers, structure, references, filing). What only
    HTML has is in the files whose names begin with html.

    The style sheet and the script of the search are files of their own
    beside this one (dazy.css, dazy-search.js), taken in as entities and
    written beside the pages by the stylesheet: they begin with a comment
    that opens a marked section of character data, hold no quotation
    mark and no backslash, and are otherwise what they are called.

    One specification, "html"; a stylesheet of one's own uses it and
    defines again what it wants otherwise:

      ENTITY html.dsl SYSTEM "html.dsl" CDATA DSSSL     (in its DOCTYPE)
      style-specification use="html"
      external-specification id="html" document="html.dsl"

    Copyright (c) 2026 Ralf Schleitzer. MIT: the text is the file
    LICENSE of the outfit, in the directory above this one.
-->
<style-sheet>
<style-specification id="html">
<style-specification-body>

;; The flow objects of the SGML transformation, declared before they are
;; used.

(declare-flow-object-class element
  "UNREGISTERED::James Clark//Flow Object Class::element")
(declare-flow-object-class empty-element
  "UNREGISTERED::James Clark//Flow Object Class::empty-element")
(declare-flow-object-class document-type
  "UNREGISTERED::James Clark//Flow Object Class::document-type")
(declare-flow-object-class entity
  "UNREGISTERED::James Clark//Flow Object Class::entity")
(declare-flow-object-class formatting-instruction
  "UNREGISTERED::James Clark//Flow Object Class::formatting-instruction")
(declare-flow-object-class directory
  "UNREGISTERED::Dazzle//Flow Object Class::directory")
(declare-flow-object-class file-copy
  "UNREGISTERED::Dazzle//Flow Object Class::file-copy")

;; The texts of the two files the stylesheet writes beside the pages.
(define %html-css-text% "&dazy.css;")
(define %html-script-text% "&dazy-search.js;")

&param;
&html-param;
&lib;
&names;
&text;
&text-en;
&text-de;
&labels;
&numbers;
&structure;
&references;
&filing;
&html-lib;
&html-pages;
&html-book;
&html-blocks;
&html-verbatim;
&html-code;
&html-tables;
&html-inlines;
&html-media;
&html-index;
&html-more;

</style-specification-body>
</style-specification>
</style-sheet>
