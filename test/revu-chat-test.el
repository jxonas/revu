;;; revu-chat-test.el --- Tests for the chat Export and the Hand-off  -*- lexical-binding: t; -*-

;;; Commentary:

;; Every test drives the commands in a review buffer over the fixture
;; repository and asserts on what a reviewer or an agent would see: the
;; kill ring, the buffer and the Sidecar on disk.

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'revu)
(require 'revu-fixture)

(defun revu-chat-test--abbreviated (root revision)
  "Return REVISION abbreviated as git abbreviates it in ROOT."
  (revu-fixture-git-output root "rev-parse" "--short" revision))

(defun revu-chat-test--write-sidecar (root name review)
  "Write REVIEW as the Sidecar called NAME under ROOT, as an agent would."
  (let ((coding-system-for-write 'utf-8-unix))
    (write-region (revu-review-encode review) nil
                  (expand-file-name (format ".revu/reviews/%s.json" name) root)
                  nil 'silent)))

(defun revu-chat-test--said (command)
  "Call COMMAND and return the last message it showed."
  (let (said)
    (cl-letf (((symbol-function 'message)
               (lambda (format &rest args)
                 (setq said (and format (apply #'format-message format args))))))
      (funcall command))
    said))

(ert-deftest revu-chat-copies-the-review-wide-annotation-first-numbered-and-quoted ()
  "W copies each Annotation with its number, its Kind and its quoted line."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (revu-annotate-line "question" "Why not a constant?")
      (revu-annotate-review "change" "Split this into two commits.")
      (should (equal (revu-hand-off) (current-kill 0)))
      (should (equal (current-kill 0)
                     (concat "Review of worktree vs "
                             (revu-chat-test--abbreviated root "HEAD") "\n"
                             "\n"
                             "1. [change] the whole Review\n"
                             "   Split this into two commits.\n"
                             "\n"
                             "2. [question] alpha.txt:7\n"
                             "   > alpha seven in the worktree\n"
                             "   Why not a constant?\n"))))))

(ert-deftest revu-chat-names-a-range-as-typed-and-the-commit-read ()
  "A range typed by name opens with the names and the head it read."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-range "main" "feature")
      (revu-fixture-goto-line-matching "^\\+alpha three on feature$")
      (revu-annotate-line "note" "Fine.")
      (revu-hand-off)
      (should (equal (current-kill 0)
                     (concat "Review of main..feature at "
                             (revu-chat-test--abbreviated root "feature") "\n"
                             "\n"
                             "1. [note] alpha.txt:3\n"
                             "   > alpha three on feature\n"
                             "   Fine.\n"))))))

(ert-deftest revu-chat-copies-only-what-is-new-or-edited-and-keeps-numbers ()
  "A second W copies what was added or edited since, under kept numbers."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "change" "Split this into two commits.")
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (revu-annotate-line "question" "Why not a constant?")
      (revu-hand-off)
      (revu-fixture-goto-line-matching "^ +Split this into two commits\\.$")
      (revu-annotate-edit "Split this into three commits.")
      (revu-fixture-goto-line-matching "^\\+beta two staged$")
      (revu-annotate-line "note" "Staged.")
      (revu-hand-off)
      (should (equal (current-kill 0)
                     (concat "Review of worktree vs "
                             (revu-chat-test--abbreviated root "HEAD") "\n"
                             "\n"
                             "1. [change] the whole Review\n"
                             "   Split this into three commits.\n"
                             "\n"
                             "3. [note] beta.txt:2\n"
                             "   > beta two staged\n"
                             "   Staged.\n"))))))

(ert-deftest revu-chat-copies-everything-under-a-prefix-argument ()
  "With a prefix argument W copies every Annotation, numbers unchanged."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "change" "One.")
      (revu-annotate-review "note" "Two.")
      (revu-hand-off)
      (let ((first (current-kill 0)))
        (should (equal (revu-hand-off t) first))))))

(ert-deftest revu-chat-with-nothing-to-copy-leaves-the-kill-ring-and-sidecar ()
  "With nothing new, W says so, copies nothing and writes nothing."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (kill-new "the reviewer's last kill")
      (should-not (revu-hand-off))
      (should (equal (current-kill 0) "the reviewer's last kill"))
      (revu-annotate-review "note" "One.")
      (revu-hand-off)
      (kill-new "the reviewer's last kill")
      (let ((before (revu-fixture-sidecar-text root "worktree")))
        (should-not (revu-hand-off))
        (should (equal (current-kill 0) "the reviewer's last kill"))
        (should (equal (revu-fixture-sidecar-text root "worktree") before))))))

(ert-deftest revu-chat-says-why-there-is-nothing-to-copy ()
  "W says whether the Review has no Annotations or has handed them all over.
An empty Review gets no hint of a prefix argument, which would copy nothing."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (should (equal (revu-chat-test--said (lambda () (revu-hand-off t)))
                     "Nothing to hand off: the Review has no Annotations"))
      (revu-annotate-review "note" "One.")
      (revu-hand-off)
      (should (string-prefix-p
               "Nothing to hand off: every Annotation has been handed over"
               (revu-chat-test--said #'revu-hand-off))))))

(ert-deftest revu-chat-keeps-one-blank-line-after-an-empty-body ()
  "An Annotation an agent left with an empty body is followed by one blank line."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "One.")
      (revu-annotate-review "note" "Two.")
      (let* ((review (revu-review))
             (first (aref (revu-review-annotations review) 0)))
        (revu-chat-test--write-sidecar
         root "worktree"
         (revu-review-replace-annotation
          review (revu-annotation-set-body first ""))))
      (revu-reload)
      (should (equal (revu-hand-off)
                     (concat "Review of worktree vs "
                             (revu-chat-test--abbreviated root "HEAD") "\n"
                             "\n"
                             "1. [note] the whole Review\n"
                             "\n"
                             "2. [note] the whole Review\n"
                             "   Two.\n"))))))

(ert-deftest revu-chat-numbers-show-survive-reload-and-are-never-reused ()
  "The buffer shows each number, a reload keeps it, and a deleted one stays gone."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "One.")
      (revu-annotate-review "note" "Two.")
      (revu-hand-off)
      (should (string-match-p "^ +note #1 \\[fresh\\]$" (revu-fixture-render)))
      (should (string-match-p "^ +note #2 \\[fresh\\]$" (revu-fixture-render)))
      (revu-reload)
      (should (string-match-p "^ +note #2 \\[fresh\\]$" (revu-fixture-render)))
      (revu-fixture-goto-line-matching "^ +Two\\.$")
      (revu-annotate-delete)
      (revu-annotate-review "note" "Three.")
      (revu-hand-off)
      (should (string-match-p "^3\\. \\[note\\] the whole Review$" (current-kill 0)))
      (should (equal (alist-get 'next_number (revu-fixture-sidecar root "worktree"))
                     4)))))

(ert-deftest revu-chat-copies-removed-lines-files-and-multi-line-bodies ()
  "A removed line gives its old number, a file has no quote, a body is indented."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^-beta two$")
      (revu-annotate-line "note" "Why did this go?")
      (revu-fixture-goto-line-matching "^modified +beta\\.txt$")
      (revu-annotate-file "change" "First line.\n\nThird line.")
      (revu-hand-off)
      (should (equal (current-kill 0)
                     (concat "Review of worktree vs "
                             (revu-chat-test--abbreviated root "HEAD") "\n"
                             "\n"
                             "1. [change] beta.txt\n"
                             "   First line.\n"
                             "\n"
                             "   Third line.\n"
                             "\n"
                             "2. [note] beta.txt, removed at old line 2\n"
                             "   > beta two\n"
                             "   Why did this go?\n"))))))

(ert-deftest revu-chat-quotes-the-text-at-the-line-it-names ()
  "The quote comes from the content the line was found in, not an older diff.
An edit on disk the buffer has not been reloaded over moves the line, and
the item names the new line with the text that is there."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (revu-annotate-line "question" "Why?")
      (revu-fixture-write-file
       root "alpha.txt"
       (concat "inserted\n"
               (replace-regexp-in-string "alpha seven" "alpha seven in the worktree"
                                         revu-fixture-alpha-baseline t t)))
      (revu-hand-off)
      (should (string-suffix-p
               "1. [question] alpha.txt:8\n   > alpha seven in the worktree\n   Why?\n"
               (current-kill 0))))))

(ert-deftest revu-chat-quotes-a-pasted-diff-from-the-diff-itself ()
  "A patch has no content to read, so its lines are quoted from the diff."
  (revu-fixture-in-repo root
    (let ((text (revu-fixture-git-output root "diff" "main..feature")))
      (with-temp-buffer
        (insert text)
        (revu-diff-buffer (current-buffer) "pasted")))
    (with-current-buffer "*revu: pasted*"
      (revu-fixture-goto-line-matching "^\\+alpha three on feature$")
      (revu-annotate-line "note" "Pasted.")
      (revu-hand-off)
      (should (string-suffix-p
               "1. [note] alpha.txt:3\n   > alpha three on feature\n   Pasted.\n"
               (current-kill 0))))))

(ert-deftest revu-chat-shortens-a-long-range-in-the-middle ()
  "A range longer than ten lines quotes its first and last five."
  (revu-fixture-in-repo root
    (revu-fixture-write-file
     root "long.txt"
     (mapconcat (lambda (n) (format "long %d\n" n)) (number-sequence 1 15) ""))
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^\\+long 1$")
      (revu-annotate-hunk "note" "Too long.")
      (revu-hand-off)
      (should (string-suffix-p
               (concat "1. [note] long.txt:1-15\n"
                       "   > long 1\n   > long 2\n   > long 3\n   > long 4\n   > long 5\n"
                       "   > [... 5 lines ...]\n"
                       "   > long 11\n   > long 12\n   > long 13\n   > long 14\n   > long 15\n"
                       "   Too long.\n")
               (current-kill 0))))))

(ert-deftest revu-chat-quotes-what-an-orphan-was-made-on ()
  "An orphaned Annotation quotes its recorded text and says it is gone."
  (revu-fixture-in-repo root
    (revu-file (expand-file-name "README.md" root) "plain")
    (with-current-buffer (revu-buffer-name "plain")
      (revu-fixture-goto-line-matching "^# Fixture$")
      (revu-annotate-line "note" "The title."))
    (revu-fixture-git-output root "mv" "README.md" "READTHIS.md")
    (with-current-buffer (revu-buffer-name "plain")
      (revu-reload)
      (revu-hand-off)
      (should (equal (current-kill 0)
                     (concat "Review of file README.md\n"
                             "\n"
                             "1. [note] README.md:1\n"
                             "   Not found any more; it was made on:\n"
                             "   > # Fixture\n"
                             "   The title.\n"))))))

(ert-deftest revu-chat-header-counts-what-is-not-handed-over ()
  "The header counts the Annotations not handed over, and W clears it."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "One.")
      (should (string-match-p "^Annotations: 1 (1 note), 1 not handed over$"
                              (revu-fixture-render)))
      (revu-hand-off)
      (should (string-match-p "^Annotations: 1 (1 note)$" (revu-fixture-render)))
      (revu-fixture-goto-line-matching "^ +One\\.$")
      (revu-annotate-edit "One, said better.")
      (should (string-match-p "^Annotations: 1 (1 note), 1 not handed over$"
                              (revu-fixture-render))))))

(ert-deftest revu-chat-refuses-when-the-sidecar-changed-on-disk ()
  "W checks the write guard first: the kill ring and the Sidecar stand."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "One.")
      (let ((review (revu-fixture-sidecar root "worktree")))
        (revu-chat-test--write-sidecar
         root "worktree" (append review '((agent . "was here")))))
      (let ((before (revu-fixture-sidecar-text root "worktree")))
        (kill-new "the reviewer's last kill")
        (should-error (revu-hand-off) :type 'revu-sidecar-changed)
        (should (equal (current-kill 0) "the reviewer's last kill"))
        (should (equal (revu-fixture-sidecar-text root "worktree") before))))))

(ert-deftest revu-chat-keeps-fields-it-does-not-know-through-a-hand-off ()
  "A Sidecar without the Hand-off fields opens, and unknown fields survive W."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "One.")
      (let* ((review (revu-fixture-sidecar root "worktree"))
             (annotations (revu-review-annotations review)))
        (should-not (assq 'number (aref annotations 0)))
        (aset annotations 0 (append (aref annotations 0) '((mood . "calm"))))
        (revu-chat-test--write-sidecar
         root "worktree" (append review '((agent . "was here")))))
      (revu-reload)
      (revu-hand-off)
      (let* ((review (revu-fixture-sidecar root "worktree"))
             (annotation (aref (revu-review-annotations review) 0)))
        (should (equal (alist-get 'agent review) "was here"))
        (should (equal (alist-get 'mood annotation) "calm"))
        (should (equal (alist-get 'number annotation) 1))
        (should (stringp (alist-get 'sent annotation)))
        (should (stringp (alist-get 'handed_off review)))))))

(ert-deftest revu-chat-sidecar-refuses-new-fields-of-the-wrong-type ()
  "A number, sent mark, Hand-off time or counter of the wrong type refuses."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "One.")
      (let ((good (revu-fixture-sidecar root "worktree")))
        (dolist (bad (list (cons 'annotation '(number . "1"))
                           (cons 'annotation '(number . 0))
                           (cons 'annotation '(sent . 5))
                           (cons 'review '(handed_off . 3))
                           (cons 'review '(next_number . 0))))
          (let* ((review (copy-tree good t))
                 (review (if (eq (car bad) 'review)
                             (append review (list (cdr bad)))
                           (let ((annotations (revu-review-annotations review)))
                             (aset annotations 0 (append (aref annotations 0)
                                                         (list (cdr bad))))
                             review))))
            (should-error (revu-review-decode (revu-review-encode review))
                          :type 'revu-invalid-sidecar)))))))

(ert-deftest revu-chat-leaves-the-revdiff-export-as-it-was ()
  "`revu-export-kill' copies the same markdown before and after a Hand-off."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (revu-annotate-line "question" "Why not a constant?")
      (let ((before (progn (revu-export-kill) (current-kill 0))))
        (revu-hand-off)
        (should (equal (revu-export-kill) before))))))

(provide 'revu-chat-test)
;;; revu-chat-test.el ends here
