;;; revu-touched-test.el --- Tests for touched Annotations  -*- lexical-binding: t; -*-

;;; Commentary:

;; After a Hand-off, an Annotation that was handed over, is not settled,
;; and whose lines have changed since is touched: its heading says so
;; and the header counts it.  The tests open a Review over the fixture
;; repository, hand it off with W, change what the Source holds, and
;; read the headings and the header the reviewer reads.  The last test
;; is the whole exchange with an agent, from the first copy to the
;; second.

;;; Code:

(require 'ert)
(require 'revu)
(require 'revu-fixture)

(defun revu-touched-test--heading (regexp)
  "Return the heading of the Annotation whose body line matches REGEXP."
  (revu-fixture-goto-line-matching regexp)
  (let ((section (magit-current-section)))
    (while (not (object-of-class-p section 'revu-annotation-section))
      (setq section (oref section parent)))
    (save-excursion
      (goto-char (oref section start))
      (buffer-substring-no-properties (point) (line-end-position)))))

(defun revu-touched-test--line (label)
  "Return the header line LABEL opens, without its label, or nil."
  (save-excursion
    (goto-char (point-min))
    (when (re-search-forward (format "^%s: *\\(.*\\)$" label) nil t)
      (match-string-no-properties 1))))

(defun revu-touched-test--alpha (&rest replacements)
  "Return the alpha baseline with each (FROM . TO) of REPLACEMENTS applied."
  (let ((text revu-fixture-alpha-baseline))
    (pcase-dolist (`(,from . ,to) replacements)
      (setq text (replace-regexp-in-string (regexp-quote from) to text t t)))
    text))

(defun revu-touched-test--commit-alpha (root content)
  "Point feature in ROOT at a commit on it that writes CONTENT to alpha.txt.
The tree is built in an index of its own, so the fixture\\='s worktree,
index and checked-out branch stay as they are."
  (let* ((index (make-temp-file "revu-index-"))
         (process-environment (cons (concat "GIT_INDEX_FILE=" index)
                                    process-environment)))
    (unwind-protect
        (let ((blob (with-temp-buffer
                      (insert content)
                      (let ((default-directory root))
                        (call-process-region (point-min) (point-max) "git"
                                             t t nil "hash-object" "-w" "--stdin"))
                      (string-trim (buffer-string)))))
          (revu-fixture-git-output root "read-tree" "feature")
          (revu-fixture-git-output root "update-index" "--add" "--cacheinfo"
                                   (format "100644,%s,alpha.txt" blob))
          (revu-fixture-git-output
           root "update-ref" "refs/heads/feature"
           (revu-fixture-git-output root "commit-tree"
                                    (revu-fixture-git-output root "write-tree")
                                    "-p" "feature" "-m" "Change alpha again")))
      (delete-file index))))

(ert-deftest revu-touched-flags-an-edited-line-and-not-a-moved-one ()
  "A handed-over Annotation whose line was edited is touched.
One whose line is the same is not, though a line added above moved it,
and the header counts the one that is."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (revu-annotate-line "question" "Why seven?")
      (revu-fixture-goto-line-matching "^ alpha nine$")
      (revu-annotate-line "note" "Nine is fine.")
      (revu-hand-off)
      (should-not (string-match-p "touched" (revu-fixture-render)))
      (revu-fixture-write-file
       root "alpha.txt"
       (concat "alpha zero\n"
               (revu-touched-test--alpha
                '("alpha seven" . "alpha seven fixed"))))
      (revu-reload)
      (should (string-match-p "^ *question #[0-9]+ touched \\[moved\\]$"
                              (revu-touched-test--heading "^ +Why seven\\?$")))
      (let ((heading (revu-touched-test--heading "^ +Nine is fine\\.$")))
        (should (string-match-p "\\[moved\\]$" heading))
        (should-not (string-match-p "touched" heading)))
      (should (string-match-p ", 1 touched\\'"
                              (revu-touched-test--line "Annotations"))))))

(ert-deftest revu-touched-flags-an-orphaned-annotation-that-was-handed-over ()
  "A handed-over Annotation whose line cannot be found again is touched."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (revu-annotate-line "question" "Why seven?")
      (revu-hand-off)
      (revu-fixture-write-file root "alpha.txt"
                               "alpha one\nalpha two\nalpha ten\n")
      (revu-reload)
      (should (string-match-p "touched \\[orphaned\\]$"
                              (revu-touched-test--heading "^ +Why seven\\?$"))))))

(ert-deftest revu-touched-flags-an-edited-line-of-a-plain-file ()
  "A handed-over Annotation on an edited line of a plain file is touched.
A plain file keeps no diff to compare with, so its text having gone
from its line is enough."
  (revu-fixture-in-repo root
    (revu-file (expand-file-name "README.md" root) "plain")
    (with-current-buffer (revu-buffer-name "plain")
      (revu-fixture-goto-line-matching "^Untouched by any diff\\.$")
      (revu-annotate-line "question" "Is this true?")
      (revu-hand-off)
      (should-not (revu-touched-test--line "Hand-off"))
      (revu-fixture-write-file root "README.md"
                               "# Fixture\n\nTouched by the agent.\n")
      (revu-reload)
      (should (string-match-p " touched "
                              (revu-touched-test--heading "^ +Is this true\\?$"))))))

(ert-deftest revu-touched-flags-an-edit-in-the-middle-of-a-range ()
  "An edit between the first and last lines of a range flags it.
Those two lines keep their text, so the edited line being new since the
Hand-off is what flags it."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^ alpha six$")
      (let ((beginning (point)))
        (revu-fixture-goto-line-matching "^ alpha eight$")
        (revu-annotate-range beginning (line-end-position) "change"
                             "Rework six to eight."))
      (revu-hand-off)
      (should-not (string-match-p "touched" (revu-fixture-render)))
      (revu-fixture-write-file
       root "alpha.txt"
       (revu-touched-test--alpha '("alpha seven" . "alpha seven fixed")))
      (revu-reload)
      (let ((heading (revu-touched-test--heading "^ +Rework six to eight\\.$")))
        (should (string-match-p " touched" heading))
        (should (string-match-p "\\[fresh\\]$" heading))))))

(ert-deftest revu-touched-never-flags-unsent-settled-file-or-review-annotations ()
  "Only a handed-over, unsettled Annotation on lines can be touched.
An Annotation made after the Hand-off, a settled one, and those on a
file or on the whole Review are not touched when their lines change."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "On the whole.")
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (revu-annotate-file "note" "On alpha.")
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (revu-annotate-line "question" "Why seven?")
      (revu-hand-off)
      (revu-fixture-goto-line-matching "^ +Why seven\\?$")
      (revu-annotate-settle)
      (revu-fixture-goto-line-matching "^ alpha six$")
      (revu-annotate-line "note" "Six after the Hand-off.")
      (revu-fixture-write-file
       root "alpha.txt"
       (revu-touched-test--alpha '("alpha seven" . "alpha seven fixed")
                                 '("alpha six" . "alpha six fixed")))
      (revu-reload)
      (should (string-match-p "settled"
                              (revu-touched-test--heading "^ +Why seven\\?$")))
      (should-not (string-match-p "touched" (revu-fixture-render))))))

(ert-deftest revu-touched-follows-the-whole-exchange-with-an-agent ()
  "Annotate, copy, let the agent commit, move the tip, then copy again.
After the move the reviewer sees what is new and which Annotation the
agent touched; settling it clears the flag, and the next copy carries
only the Annotation added since."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-range "main" "feature")
      (revu-annotate-review "change" "Split it in two.")
      (revu-fixture-goto-line-matching "^\\+alpha three on feature$")
      (revu-annotate-line "question" "Why on feature?")
      (revu-fixture-goto-line-matching "^ alpha five$")
      (revu-annotate-line "note" "Leave five alone.")
      (revu-hand-off)
      (let ((copied (current-kill 0)))
        (should (string-match-p "Split it in two\\." copied))
        (should (string-match-p "Why on feature\\?" copied))
        (should (string-match-p "Leave five alone\\." copied)))
      (revu-touched-test--commit-alpha
       root (concat "alpha zero\n"
                    (revu-touched-test--alpha
                     '("alpha three" . "alpha three fixed"))))
      (revu-reload)
      (should (equal (revu-touched-test--line "Head")
                     "feature is 1 commit ahead"))
      (revu-move-tip)
      (should-not (revu-touched-test--line "Head"))
      (let ((marked nil))
        (save-excursion
          (goto-char (point-min))
          (while (not (eobp))
            (when (equal (get-text-property (point) 'line-prefix)
                         revu-render-new-glyph)
              (push (buffer-substring-no-properties (point) (line-end-position))
                    marked))
            (forward-line 1)))
        (should (equal (nreverse marked) '("+alpha zero" "+alpha three fixed"))))
      (should (equal (revu-touched-test--line "Hand-off") "1 hunk: 1 changed"))
      (should (string-match-p " touched \\[moved\\]$"
                              (revu-touched-test--heading "^ +Why on feature\\?$")))
      (should-not (string-match-p "touched" (revu-touched-test--heading
                                             "^ +Leave five alone\\.$")))
      (should-not (string-match-p "touched" (revu-touched-test--heading
                                             "^ +Split it in two\\.$")))
      (should (string-match-p ", 1 touched\\'"
                              (revu-touched-test--line "Annotations")))
      (revu-fixture-goto-line-matching "^ +Why on feature\\?$")
      (revu-annotate-settle)
      (should-not (string-match-p "touched" (revu-touched-test--line "Annotations")))
      (should (string-match-p "settled"
                              (revu-touched-test--heading "^ +Why on feature\\?$")))
      (revu-fixture-goto-line-matching "^\\+alpha zero$")
      (revu-annotate-line "question" "Why zero?")
      (revu-hand-off)
      (let ((copied (current-kill 0)))
        (should (string-match-p "Why zero\\?" copied))
        (should-not (string-match-p "Why on feature\\|Leave five\\|Split it"
                                    copied))))))

(provide 'revu-touched-test)
;;; revu-touched-test.el ends here
