;; names.dsl -- which elements the document type lets hold text, and which
;; hold nothing. WRITTEN BY names.py FROM dazy.dtd: change that, not this.

(define %text-elements%
  '(
    "abbrev" "accel" "acronym" "address" "alt" "application" "arg"
    "artpagenums" "attribution" "authorinitials" "bibliocoverage" "biblioid"
    "bibliomisc" "bibliomixed" "bibliomset" "bibliorelation" "bibliosource"
    "bridgehead" "buildtarget" "caption" "citation" "citebiblioid"
    "citetitle" "city" "classname" "classsynopsisinfo" "code" "command"
    "computeroutput" "confdates" "confnum" "confsponsor" "conftitle"
    "constant" "contractnum" "contractsponsor" "contrib" "country"
    "database" "date" "edition" "email" "emphasis" "entry" "enumidentifier"
    "enumitemdescription" "enumname" "enumvalue" "envar" "errorcode"
    "errorname" "errortext" "errortype" "exceptionname" "fax" "filename"
    "firstname" "firstterm" "foreignphrase" "funcdef" "funcparams"
    "funcsynopsisinfo" "function" "givenname" "glosssee" "glossseealso"
    "glossterm" "guibutton" "guiicon" "guilabel" "guimenu" "guimenuitem"
    "guisubmenu" "hardware" "holder" "honorific" "initializer"
    "interfacename" "issuenum" "jobtitle" "keycap" "keycode" "keysym"
    "keyword" "label" "lhs" "lineage" "lineannotation" "link" "literal"
    "literallayout" "macroname" "manvolnum" "markup" "mathphrase" "member"
    "meta" "methodname" "mml:mi" "mml:mn" "mml:mo" "mml:mtext" "modifier"
    "mousebutton" "msgaud" "msglevel" "msgorig" "nonterminal" "olink"
    "option" "optional" "orgdiv" "orgname" "otheraddr" "othername" "package"
    "pagenums" "para" "paramdef" "parameter" "personname" "phone" "phrase"
    "pob" "postcode" "primary" "primaryie" "productname" "productnumber"
    "programlisting" "prompt" "property" "pubdate" "publishername" "quote"
    "refclass" "refdescriptor" "refentrytitle" "refmiscinfo" "refname"
    "refpurpose" "releaseinfo" "remark" "replaceable" "returnvalue"
    "revnumber" "revremark" "rhs" "screen" "secondary" "secondaryie" "see"
    "seealso" "seealsoie" "seeie" "seg" "segtitle" "seriesvolnums"
    "shortaffil" "simpara" "specializedtemplate" "state" "street"
    "subjectterm" "subscript" "subtitle" "superscript" "surname" "symbol"
    "synopfragmentref" "synopsis" "synopsisinfo" "systemitem" "tag" "td"
    "template" "templatename" "term" "termdef" "tertiary" "tertiaryie" "th"
    "title" "titleabbrev" "tocentry" "token" "trademark" "type"
    "typedefname" "unionname" "uri" "userinput" "varname" "volumenum"
    "wordasword" "year"))

(define %empty-elements%
  '(
    "anchor" "arc" "biblioref" "co" "col" "colspec" "constraint" "coref"
    "footnoteref" "locator" "mml:mspace" "multimediaparam" "productionrecap"
    "sbr" "spanspec" "varargs" "void" "xref"))

;; What may stand in a line of text: what the document type takes in an
;; emphasis.
(define %inline-elements%
  '(
    "abbrev" "accel" "acronym" "alt" "anchor" "annotation" "application"
    "author" "biblioref" "buildtarget" "citation" "citebiblioid"
    "citerefentry" "citetitle" "classname" "code" "command" "computeroutput"
    "constant" "coref" "database" "date" "editor" "email" "emphasis"
    "enumidentifier" "enumname" "enumvalue" "envar" "errorcode" "errorname"
    "errortext" "errortype" "exceptionname" "filename" "firstterm"
    "footnote" "footnoteref" "foreignphrase" "function" "glossterm"
    "guibutton" "guiicon" "guilabel" "guimenu" "guimenuitem" "guisubmenu"
    "hardware" "indexterm" "initializer" "inlineequation"
    "inlinemediaobject" "interfacename" "jobtitle" "keycap" "keycode"
    "keycombo" "keysym" "link" "literal" "macroname" "markup" "menuchoice"
    "methodname" "modifier" "mousebutton" "nonterminal" "olink" "ooclass"
    "ooexception" "oointerface" "option" "optional" "org" "orgname"
    "package" "parameter" "person" "personname" "phrase" "productname"
    "productnumber" "prompt" "property" "quote" "remark" "replaceable"
    "returnvalue" "revnumber" "shortcut" "subscript" "superscript" "symbol"
    "systemitem" "tag" "templatename" "termdef" "token" "trademark" "type"
    "typedefname" "unionname" "uri" "userinput" "varname" "wordasword"
    "xref"))
