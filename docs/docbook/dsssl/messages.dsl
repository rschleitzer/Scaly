;; messages.dsl -- the messages a program gives, and what they mean.
;;
;; A set of messages: each entry the message itself, in the typewriter
;; face and bold, what is said of it under it (its level, where it comes
;; from, whom it is for, each behind its word), and the explanation. The
;; texts are blocks of the document, each set by its own rule; what the
;; stylesheet adds is a group around them and the word before a line.

(element msgset
  (make display-group
    space-before: %block-sep%
    space-after: %block-sep%
    (process-children)))

(element msgentry
  (make display-group
    space-before: %block-sep%
    (process-children)))

(element simplemsgentry
  (make display-group
    space-before: %block-sep%
    (process-children)))

;; The message: its main text, and under it what belongs to it.
(element msg (make display-group (process-children)))

(element msgmain
  (make display-group
    font-family-name: %mono-font-family%
    font-weight: 'bold
    (process-children)))

(element msgsub
  (make display-group
    font-family-name: %mono-font-family%
    start-indent: (+ (inherited-start-indent) 1em)
    (process-children)))

(element msgrel
  (make display-group
    font-family-name: %mono-font-family%
    start-indent: (+ (inherited-start-indent) 1em)
    (process-children)))

;; The text of a message. In a simple entry it is the message itself.
(element msgtext
  (if (equal? (gi (parent (current-node))) "simplemsgentry")
      (make display-group
        font-family-name: %mono-font-family%
        font-weight: 'bold
        (process-children))
      (make display-group (process-children))))

(element msginfo
  (make display-group
    font-size: (* %bf-size% %smaller-size-factor%)
    start-indent: (+ (inherited-start-indent) 1em)
    (process-children)))

;; "Level: fatal", "Origin: the parser", "Audience: operators".
(define (message-fact)
  (make paragraph
    (make sequence
      font-weight: 'bold
      (literal (element-word (current-node)) ": "))
    (process-children)))

(element msglevel (message-fact))
(element msgorig (message-fact))
(element msgaud (message-fact))

(element msgexplan
  (make display-group
    space-before: %para-sep%
    start-indent: (+ (inherited-start-indent) 1em)
    (process-children)))
