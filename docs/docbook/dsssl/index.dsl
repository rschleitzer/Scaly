;; index.dsl -- an index made of the index terms of the document.
;;
;; An index that holds entries is set as the document has it. One that
;; holds none is made here: every index term of the book it stands in (of
;; the whole document for a setindex; of its type where the index says
;; one) is a line under what it is filed under, in the order of the
;; alphabet, with the number of the page it stands on, and the number
;; leads there.
;;
;;   T
;;   tides, 12, 31
;;     neap, 14
;;     spring, 13-15              a range, from where it begins to its end
;;     see also moon
;;
;; What the entries are and how they are filed is in filing.dsl, which
;; the index of the HTML pages is made of too; here are the lines.
;;
;; The number of a page is something the engine sets, not something a
;; stylesheet can look at: the stylesheet writes every number, and the
;; engine leaves out the one that says the page before it again.
;;
;; What stays together: a letter with its first entry, a word with the
;; first line under it (keep-with-next?), and the end of a term with its
;; first page number, "see" with what it names (a no-break space).

;; ----------------------------------------------------------------- lines

;; Three things of an index are the engine's. A number that says the
;; same page as the one before it in its line is left out, with what
;; stands between them (page-number-once?): a term that stands twice on a
;; page has its page once, and a range on one page is that page. The
;; lines stand in columns under the heading (column-set, balance-columns?
;; -- %index-columns%). And where it is wanted (%index-repeat-primary%)
;; an entry that has lines under it is a table, its word the head: the
;; head of a table is set again where the table goes on, on the next
;; page. That is for an index of ONE column: in columns the engine takes
;; a table that is divided to the next page, not to the next column, and
;; the columns beside it stay empty. An engine that has none of the three
;; sets the index in one column, every number as often as it comes.
(declare-characteristic page-number-once?
  "UNREGISTERED::Dazzle//Characteristic::page-number-once?" #f)
(declare-characteristic column-set
  "UNREGISTERED::Dazzle//Characteristic::column-set" "")
(declare-characteristic balance-columns?
  "UNREGISTERED::Dazzle//Characteristic::balance-columns?" #f)

;; What stands in the columns of an index: columns of one width,
;; %index-column-sep% between them. (The engine is told each column by
;; the room before it and its width, in points.) Where the pages have
;; columns themselves (%page-n-columns%) the index stands in those.
(define (in-index-columns content)
  (if (and (> %index-columns% 1) (= %page-n-columns% 1))
      (make display-group
        column-set: (index-column-set (inherited-start-indent))
        balance-columns?: %index-balance-columns%
        content)
      content))

(define (index-column-set indent)
  (let* ((width (/ (- (- %text-width% indent)
                      (* (- %index-columns% 1) %index-column-sep%))
                   %index-columns%))
         (one (string-append (number->string (/ %index-column-sep% 1pt)) " " (number->string (/ width 1pt)))))
    (let loop ((k 1) (set (string-append "0 " (number->string (/ width 1pt)))))
      (if (= k %index-columns%) set (loop (+ k 1) (string-append set " " one))))))

;; The index of this element, made. (Lines the stylesheet writes: made in
;; a mode, see lib.dsl.)
(mode index-made
  (default
    (let* ((nd (current-node))
           (groups (grouped (arranged (index-entries (index-scope nd) (attr-text "type" nd)) 0))))
      (make display-group
        quadding: 'start
        (let loop ((rest (by-primary groups)) (before #f) (out (empty-sosofo)))
          (if (null? rest)
              out
              (loop (cdr rest)
                    (car (car (car rest)))
                    (sosofo-append out (index-entry (car rest) before nd)))))))))

;; An entry of the index: the line of its primary and, under it, those
;; of its secondaries and tertiaries. `before` is the entry before it.
(define (index-entry groups before index)
  (let* ((first (car (car groups)))
         (letter (key-head (car first)))
         (alone? (equal? (key-text (cadr first)) ""))
         (under (if alone? (cdr groups) groups))
         (table? (and %index-repeat-primary% (= %index-columns% 1) (not (null? under))))
         ;; (a word that has lines under it is not the last line of its
         ;; column or page with those lines on the next: it goes with the
         ;; first of them, as the letter goes with its first entry)
         (head (made-line 0 (shown-term (apply append groups) "primary") "primary"
                          (if alone? (car groups) '()) index
                          (and (not table?) (not (null? under))))))
    (sosofo-append
      (if (or (not before) (not (equal? letter (key-head (car before)))))
          (make paragraph
            font-family-name: %title-font-family%
            font-weight: 'bold
            keep-with-next?: #t
            ;; (the first stands at the head of the columns: no room
            ;; over it, or the first column begins lower than the next)
            space-before: (if before %block-sep% 0pt)
            space-after: (/ %para-sep% 2)
            (literal (cond ((equal? letter "") (gentext "index-symbols" index))
                           ((equal? letter "0") (gentext "index-numbers" index))
                           (else letter))))
          (empty-sosofo))
      (if table?
          (make table
            (make table-part
              (make table-column column-number: 1 width: (table-unit 1))
              (make sequence
                label: 'header
                (make table-row (bare-cell head)))
              (lines-under under index #t)))
          (sosofo-append head (lines-under under index #f))))))

;; The lines under a primary: of each group its secondary where that is
;; new, and its tertiary -- each a row of the entry's table, or a line.
(define (lines-under groups index rows?)
  (let loop ((rest groups) (before #f) (out (empty-sosofo)))
    (if (null? rest)
        out
        (let* ((group (car rest))
               (e (car group))
               (new2? (not (and before (equal? (key-text (cadr e)) (key-text (cadr before))))))
               (third? (not (equal? (key-text (caddr e)) "")))
               (row (lambda (line) (if rows? (make table-row (bare-cell line)) line))))
          (loop (cdr rest)
                e
                (sosofo-append out
                  (if new2?
                      (row (made-line 1 (shown-term (of-secondary rest) "secondary") "secondary"
                                      (if third? '() group) index
                                      (and (not rows?) third?)))
                      (empty-sosofo))
                  (if third?
                      (row (made-line 2 (shown-term group "tertiary") "tertiary" group index #f))
                      (empty-sosofo))))))))

;; The entries of the groups that begin a list and have the secondary of
;; its first.
(define (of-secondary groups)
  (let ((text (key-text (cadr (car (car groups))))))
    (let loop ((rest groups) (out '()))
      (if (or (null? rest) (not (equal? (key-text (cadr (car (car rest)))) text)))
          out
          (loop (cdr rest) (append out (car rest)))))))

;; One line: the text of a part of the term, and behind it the pages of
;; the entries and what they refer to. What marks the text up is set as
;; it is in the text -- an identifier in the typewriter face, a key as a
;; key --: `term` is the one of the line's terms that has markup
;; (filing.dsl, shown-term). `with-next?`: the line has lines under it
;; and stays with the first of them.
(define (made-line level term name entries index with-next?)
  (make paragraph
    page-number-once?: #t
    keep-with-next?: with-next?
    space-before: 0pt
    space-after: 0pt
    start-indent: (+ (inherited-start-indent) (* level 1em) 2em)
    first-line-start-indent: -2em
    (with-mode again (process-node-list (children (first-child term name))))
    ;; (the first number is not parted from the end of the term: a
    ;; number alone on the line turned over says nothing of what it is
    ;; the page of -- the line is broken inside the term instead)
    (let loop ((rest entries) (first? #t) (out (empty-sosofo)))
      (if (null? rest)
          out
          (let ((term (cadddr (car rest))))
            (loop (cdr rest)
                  (and first? (not (says-pages? term)))
                  (sosofo-append out (entry-pages term index first?))))))
    (entry-references entries "see" "index-see" index)
    (entry-references entries "seealso" "index-seealso" index)))

;; What stands between the term and a number, and between two numbers: a
;; comma and a space -- before the FIRST number of a line a space no line
;; is broken at.
(define (before-number first?)
  (literal (if first? ",\U-00A0;" ", ")))

;; Does a term say a page in its line? (Not one that only refers to
;; another entry, nor one whose zones name nothing.)
(define (says-pages? term)
  (let ((zone (split-names (attr "zone" term))))
    (if (null? zone)
        (node-list-empty? (first-child term "see"))
        (let loop ((ids zone))
          (cond ((null? ids) #f)
                ((node-list-empty? (target-of (car ids))) (loop (cdr ids)))
                (else #t))))))

;; The number of the page a node stands on, leading there; bold for a
;; term that says it is the one to read first.
(define (page-link to term)
  (make link
    destination: (node-list-address to)
    (make sequence
      font-weight: (if (equal? (attr "significance" term) "preferred") 'bold (inherited-font-weight))
      (page-of to))))

;; ", 12" for a term where it stands; ", 12-15" for one that begins a
;; range; the pages of the elements it names (zone); nothing for one that
;; only refers to another entry.
(define (entry-pages term index first?)
  (let ((zone (split-names (attr "zone" term)))
        (id (attr-text "xml:id" term)))
    (cond ((not (null? zone))
           (let loop ((ids zone) (first? first?) (out (empty-sosofo)))
             (if (null? ids)
                 out
                 (let ((to (target-of (car ids))))
                   (if (node-list-empty? to)
                       (loop (cdr ids) first? out)
                       (loop (cdr ids)
                             #f
                             (sosofo-append out (before-number first?) (page-link to term))))))))
          ((not (node-list-empty? (first-child term "see"))) (empty-sosofo))
          ((and (equal? (attr "class" term) "startofrange") id)
           (let ((end (range-end term id index)))
             (sosofo-append
               (before-number first?)
               (page-link term term)
               (if (node-list-empty? end)
                   (empty-sosofo)
                   (sosofo-append (literal "\U-2013;") (page-link end term))))))
          (else (sosofo-append (before-number first?) (page-link term term))))))

;; "; see moon" -- what the entries refer to, each text once.
(define (entry-references entries name word index)
  (let loop ((rest entries) (said '()) (out (empty-sosofo)))
    (if (null? rest)
        out
        (let* ((part (first-child (cadddr (car rest)) name))
               (text (if (node-list-empty? part) "" (squeezed (data part)))))
          (if (or (equal? text "") (member text said))
              (loop (cdr rest) said out)
              (loop (cdr rest)
                    (cons text said)
                    (sosofo-append out
                      (literal "; ")
                      ;; (and "see" is not the last word of a line)
                      (make sequence font-posture: 'italic (literal (gentext word index) "\U-00A0;"))
                      (with-mode again (process-node-list (children part))))))))))
