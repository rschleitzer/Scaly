<!DOCTYPE style-sheet PUBLIC "-//James Clark//DTD DSSSL Style Sheet//EN" [
<!ENTITY param    SYSTEM "param.dsl">
<!ENTITY lib      SYSTEM "lib.dsl">
<!ENTITY names    SYSTEM "names.dsl">
<!ENTITY text     SYSTEM "text.dsl">
<!ENTITY text-en  SYSTEM "text-en.dsl">
<!ENTITY text-de  SYSTEM "text-de.dsl">
<!ENTITY labels   SYSTEM "labels.dsl">
<!ENTITY numbers  SYSTEM "numbers.dsl">
<!ENTITY structure SYSTEM "structure.dsl">
<!ENTITY references SYSTEM "references.dsl">
<!ENTITY filing   SYSTEM "filing.dsl">
<!ENTITY pages    SYSTEM "pages.dsl">
<!ENTITY titlepage SYSTEM "titlepage.dsl">
<!ENTITY book     SYSTEM "book.dsl">
<!ENTITY contents SYSTEM "contents.dsl">
<!ENTITY sections SYSTEM "sections.dsl">
<!ENTITY blocks   SYSTEM "blocks.dsl">
<!ENTITY lists    SYSTEM "lists.dsl">
<!ENTITY verbatim SYSTEM "verbatim.dsl">
<!ENTITY tables   SYSTEM "tables.dsl">
<!ENTITY inlines  SYSTEM "inlines.dsl">
<!ENTITY people   SYSTEM "people.dsl">
<!ENTITY links    SYSTEM "links.dsl">
<!ENTITY media    SYSTEM "media.dsl">
<!ENTITY math     SYSTEM "math.dsl">
<!ENTITY messages SYSTEM "messages.dsl">
<!ENTITY synopses SYSTEM "synopses.dsl">
<!ENTITY index    SYSTEM "index.dsl">
<!ENTITY apparatus SYSTEM "apparatus.dsl">
<!ENTITY others   SYSTEM "others.dsl">
]>
<!--
    dazy.dsl: the dazy stylesheets for DocBook, for print.

    A DSSSL stylesheet for documents held against docbook/dazy.dtd
    (DocBook 5.2.1), written for dazzle's PDF backend and for editing on
    the page it sets: every element that holds text makes its own
    paragraph or its own sequence, in its own rule, so that it has a
    place on the page while it is still empty; nothing a valid document
    can hold stops a run; and what is generated (numbers, labels, the
    contents, running heads, the text of a reference) is made from the
    element itself and what it stands in.

    One specification, "dazy", of the files named above; a stylesheet of
    one's own uses it and defines again what it wants otherwise
    (scaly.dsl beside this file is an example):

      ENTITY dazy.dsl SYSTEM "dazy.dsl" CDATA DSSSL     (in its DOCTYPE)
      style-specification use="dazy"
      external-specification id="dazy" document="dazy.dsl"

    Copyright (c) 2026 Ralf Schleitzer. MIT: the text is the file
    LICENSE of the outfit, in the directory above this one.
-->
<style-sheet>
<style-specification id="dazy">
<style-specification-body>

;; What the engine has beyond the standard, declared before it is used.

(declare-characteristic heading-level
  "UNREGISTERED::James Clark//Characteristic::heading-level" 0)
(declare-characteristic page-number-format
  "UNREGISTERED::James Clark//Characteristic::page-number-format" "1")
(declare-characteristic page-number-restart?
  "UNREGISTERED::James Clark//Characteristic::page-number-restart?" #f)
(declare-characteristic min-row-height
  "UNREGISTERED::Dazzle//Characteristic::min-row-height" 0pt)
(declare-characteristic break-after-chars
  "UNREGISTERED::Dazzle//Characteristic::break-after-chars" "")
(declare-characteristic break-before-chars
  "UNREGISTERED::Dazzle//Characteristic::break-before-chars" "")
(declare-characteristic word-wrap-char
  "UNREGISTERED::Dazzle//Characteristic::word-wrap-char" #f)

(define if-front-page
  (external-procedure "UNREGISTERED::James Clark//Procedure::if-front-page"))
(define if-first-page
  (external-procedure "UNREGISTERED::James Clark//Procedure::if-first-page"))

&param;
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
&pages;
&titlepage;
&book;
&contents;
&sections;
&blocks;
&lists;
&verbatim;
&tables;
&inlines;
&people;
&links;
&media;
&math;
&messages;
&synopses;
&index;
&apparatus;
&others;

</style-specification-body>
</style-specification>
</style-sheet>
