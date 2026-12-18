;;; revu-revision-test.el --- Tests for completing a Revision at a prompt  -*- lexical-binding: t; -*-

;;; Commentary:

;; Every prompt that reads a Revision completes over the same names, and
;; the base prompt of `revu-diff-range' completes each end of a range on
;; its own.  The table is exercised directly, through the functions
;; completion itself calls; the prompts are checked for handing it over.

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'revu)
(require 'revu-fixture)

(defconst revu-revision-test--names '("HEAD" "main" "feature" "v1")
  "The names a table under test completes over.")

(ert-deftest revu-revision-table-completes-a-lone-revision ()
  "A Revision typed on its own completes against every name."
  (let ((table (revu--revision-completion-table revu-revision-test--names)))
    (should (equal (try-completion "fea" table) "feature"))
    (should (equal (all-completions "" table) revu-revision-test--names))))

(ert-deftest revu-revision-table-completes-the-end-after-two-dots ()
  "`main..fea' completes to `main..feature', keeping the base as typed."
  (let ((table (revu--revision-completion-table revu-revision-test--names)))
    (should (equal (try-completion "main..fea" table) "main..feature"))
    (should (equal (all-completions "main..ma" table) '("main")))
    (should (equal (completion-boundaries "main..fea" table nil "") '(6 . 0)))
    (should (test-completion "main..feature" table))))

(ert-deftest revu-revision-table-completes-the-end-after-three-dots ()
  "`main...fea' completes to `main...feature'."
  (let ((table (revu--revision-completion-table revu-revision-test--names)))
    (should (equal (try-completion "main...fea" table) "main...feature"))
    (should (equal (completion-boundaries "main...fea" table nil "") '(7 . 0)))))

(ert-deftest revu-revision-table-completes-a-missing-base ()
  "`..fea' completes the head of a range whose base is left out."
  (let ((table (revu--revision-completion-table revu-revision-test--names)))
    (should (equal (try-completion "..fea" table) "..feature"))))

(ert-deftest revu-revision-table-leaves-free-text-alone ()
  "A Revision no name matches has no completion, and is not a match either.
The prompts require no match, so it is still what the reviewer gets."
  (let ((table (revu--revision-completion-table revu-revision-test--names)))
    (should-not (try-completion "main~3" table))
    (should-not (test-completion "main..main~3" table))))

(defun revu-revision-test--asking (answers thunk)
  "Call THUNK with every `completing-read' answered from ANSWERS in turn.
Return what each prompt was handed, oldest first, as a plist of its
:prompt, :table, :require-match and :initial input.  A prompt past the
last answer fails the test."
  (let (asked)
    (cl-letf (((symbol-function 'completing-read)
               (lambda (prompt table &optional _predicate require-match initial
                               &rest _)
                 (push (list :prompt prompt :table table
                             :require-match require-match :initial initial)
                       asked)
                 (or (pop answers)
                     (ert-fail (format "Unanswered prompt: %s" prompt))))))
      (save-current-buffer (funcall thunk)))
    (nreverse asked)))

(defun revu-revision-test--offers-every-name (asked)
  "Assert the prompt ASKED offers HEAD, branches and tags, no remote branch.
It must also require no match, since a Revision git reads need not be listed."
  (let ((table (plist-get asked :table)))
    (dolist (name '("HEAD" "main" "feature" "v1"))
      (should (test-completion name table)))
    (should-not (test-completion "origin/main" table))
    (should-not (plist-get asked :require-match))))

(defmacro revu-revision-test--in-repo (root &rest body)
  "Run BODY in the fixture repository at ROOT, with a tag and a remote branch."
  (declare (indent 1))
  `(revu-fixture-in-repo ,root
     (revu-fixture-git-output ,root "tag" "v1" "feature")
     (revu-fixture-git-output ,root "update-ref" "refs/remotes/origin/main" "HEAD")
     ,@body))

(ert-deftest revu-range-command-completes-the-base-and-the-head ()
  "The base and the head prompts both complete, and the head offers HEAD."
  (revu-revision-test--in-repo root
    (let ((asked (revu-revision-test--asking
                  '("main" "feature")
                  (lambda () (call-interactively #'revu-diff-range)))))
      (should (equal (mapcar (lambda (a) (plist-get a :prompt)) asked)
                     '("Base revision or range: " "Head revision: ")))
      (mapc #'revu-revision-test--offers-every-name asked)
      (should-not (plist-get (car asked) :initial))
      (should (equal (plist-get (cadr asked) :initial) "HEAD"))
      (should (get-buffer "*revu: main..feature*")))))

(ert-deftest revu-range-command-completes-the-end-of-a-range-it-reads ()
  "The base prompt's own table completes the head of a range typed there."
  (revu-revision-test--in-repo root
    (let ((asked (revu-revision-test--asking
                  '("main..feature")
                  (lambda () (call-interactively #'revu-diff-range)))))
      (should (equal (try-completion "main..fea" (plist-get (car asked) :table))
                     "main..feature"))
      (should (get-buffer "*revu: main..feature*")))))

(ert-deftest revu-range-command-takes-a-revision-nothing-names ()
  "Free text at a completing prompt still reaches git."
  (revu-revision-test--in-repo root
    (let (buffer)
      (revu-revision-test--asking
       '("feature~1..feature")
       (lambda () (setq buffer (call-interactively #'revu-diff-range))))
      (should (equal (revu-source-base
                      (revu-review-source (with-current-buffer buffer (revu-review))))
                     (revu-fixture-git-output root "rev-parse" "feature~1"))))))

(ert-deftest revu-since-and-commit-commands-offer-the-same-revisions ()
  "`revu-diff-since' and `revu-diff-commit' complete over the range prompt's names."
  (revu-revision-test--in-repo root
    (let ((since (revu-revision-test--asking
                  '("feature")
                  (lambda () (call-interactively #'revu-diff-since))))
          (commit (revu-revision-test--asking
                   '("feature")
                   (lambda () (call-interactively #'revu-diff-commit)))))
      (mapc #'revu-revision-test--offers-every-name (append since commit)))))

(ert-deftest revu-tip-prompt-completes-and-offers-head ()
  "Moving a range to a new tip completes the tip, with HEAD typed in already."
  (revu-revision-test--in-repo root
    (let ((asked (revu-revision-test--asking
                  '("feature") (lambda () (should (equal (revu--read-tip)
                                                         "feature"))))))
      (revu-revision-test--offers-every-name (car asked))
      (should (equal (plist-get (car asked) :initial) "HEAD")))))

(provide 'revu-revision-test)
;;; revu-revision-test.el ends here
