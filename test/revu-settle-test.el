;;; revu-settle-test.el --- Tests for settling an Annotation  -*- lexical-binding: t; -*-

;;; Commentary:

;; Most tests drive the commands in a review buffer over the fixture
;; repository and assert on what a reviewer or an agent would see: the
;; buffer and its faces, the kill ring, the Export on disk and the
;; Sidecar.  Two read the record and the contract directly: the type
;; check on decode, and the sentence an agent is handed.

;;; Code:

(require 'ert)
(require 'ert-x)
(require 'revu)
(require 'revu-fixture)

(defun revu-settle-test--write-sidecar (root name review)
  "Write REVIEW as the Sidecar called NAME under ROOT, as an agent would."
  (let ((coding-system-for-write 'utf-8-unix))
    (write-region (revu-review-encode review) nil
                  (expand-file-name (format ".revu/reviews/%s.json" name) root)
                  nil 'silent)))

(defun revu-settle-test--annotation-section (regexp)
  "Return the Annotation section whose heading or body matches REGEXP."
  (revu-fixture-goto-line-matching regexp)
  (let ((section (magit-current-section)))
    (while (not (object-of-class-p section 'revu-annotation-section))
      (setq section (oref section parent)))
    section))

(defun revu-settle-test--settled (root name)
  "Return the settled mark of each Annotation in the Sidecar NAME under ROOT."
  (mapcar (lambda (annotation) (alist-get 'settled annotation))
          (revu-review-annotations (revu-fixture-sidecar root name))))

(defun revu-settle-test--exported (root name)
  "Return the revdiff Export of the Review NAME under ROOT, or nil."
  (let ((file (expand-file-name (format ".revu/exports/%s.md" name) root)))
    (when (file-exists-p file)
      (with-temp-buffer
        (insert-file-contents file)
        (buffer-string)))))

(ert-deftest revu-settle-folds-and-dims-and-settling-again-unsettles ()
  "S settles the Annotation at point, and S again unsettles it.
Both are written to the Sidecar, so both survive a reload."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^\\+beta two staged$")
      (revu-annotate-line "question" "Why two?")
      (revu-fixture-goto-line-matching "^ +Why two\\?$")
      (call-interactively (keymap-lookup revu-mode-map "S"))
      (should (stringp (car (revu-settle-test--settled root "worktree"))))
      (revu-reload)
      (let ((section (revu-settle-test--annotation-section "^ *question settled ")))
        (should (revu-fixture-hidden-on-screen-p section))
        (should (eq (get-text-property (+ (oref section start) 4) 'font-lock-face)
                    'revu-settled))
        (goto-char (oref section start))
        (call-interactively (keymap-lookup revu-mode-map "S")))
      (should (equal (revu-settle-test--settled root "worktree") '(nil)))
      (should-not (assq 'settled (aref (revu-review-annotations
                                        (revu-fixture-sidecar root "worktree"))
                                       0)))
      (revu-reload)
      (let ((section (revu-settle-test--annotation-section "^ *question \\[fresh\\]$")))
        (should-not (revu-fixture-hidden-on-screen-p section))
        (should (eq (get-text-property (+ (oref section start) 4) 'font-lock-face)
                    'revu-annotation-heading))))))

(ert-deftest revu-settle-a-settled-annotation-opened-with-tab-stays-open ()
  "TAB opens a settled Annotation, and it stays open across a render."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^\\+beta two staged$")
      (revu-annotate-line "note" "Fine as it is.")
      (revu-fixture-goto-line-matching "^ +Fine as it is\\.$")
      (revu-annotate-settle)
      (let ((section (revu-settle-test--annotation-section "^ *note settled")))
        (should (revu-fixture-hidden-on-screen-p section))
        (goto-char (oref section start))
        (revu-fixture-press-tab))
      (revu-render)
      (let ((section (revu-settle-test--annotation-section "^ *note settled")))
        (should-not (revu-fixture-hidden-on-screen-p section)))
      (should (string-match-p "^ +Fine as it is\\.$" (revu-fixture-render))))))

(ert-deftest revu-settle-leaves-settled-annotations-out-of-every-copy-and-export ()
  "W, C-u W, E and the revdiff copy all leave a settled Annotation out."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "Settled on the Review.")
      (revu-fixture-goto-line-matching "^\\+beta two staged$")
      (revu-annotate-line "change" "Settled on a line.")
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (revu-annotate-line "change" "Still open.")
      (revu-fixture-goto-line-matching "^ +Settled on the Review\\.$")
      (revu-annotate-settle)
      (revu-fixture-goto-line-matching "^ +Settled on a line\\.$")
      (revu-annotate-settle)
      (let ((said (ert-with-message-capture messages
                    (revu-export)
                    messages)))
        ;; A settled Annotation on the Review is left out quietly, not
        ;; reported as dropped.
        (should-not (string-match-p "Dropped" said)))
      (should (equal (revu-settle-test--exported root "worktree")
                     "## alpha.txt:7 (+)\nStill open.\n"))
      (should (equal (revu-export-kill) "## alpha.txt:7 (+)\nStill open.\n"))
      (let ((copied (revu-hand-off)))
        (should (string-match-p "Still open\\." copied))
        (should-not (string-match-p "Settled on" copied)))
      (let ((copied (revu-hand-off t)))
        (should (string-match-p "Still open\\." copied))
        (should-not (string-match-p "Settled on" copied)))
      ;; Settled before it was ever copied, so it was never numbered.
      (should (equal (mapcar (lambda (annotation)
                               (alist-get 'number annotation))
                             (revu-review-annotations
                              (revu-fixture-sidecar root "worktree")))
                     '(nil nil 1))))))

(ert-deftest revu-settle-unsettling-leaves-the-sent-mark-as-it-was ()
  "Unsettled, an Annotation never sent is unsent again; one sent stays sent."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "Sent first.")
      (revu-hand-off)
      (revu-annotate-review "note" "Never sent.")
      (dolist (body '("Sent first" "Never sent"))
        (revu-fixture-goto-line-matching (format "^ +%s\\.$" body))
        (revu-annotate-settle))
      (dolist (heading '("^ *note #1 settled" "^ *note settled"))
        (revu-fixture-goto-line-matching heading)
        (revu-annotate-settle))
      (should (equal (revu-hand-off)
                     (concat "Review of worktree vs "
                             (revu-fixture-git-output root "rev-parse" "--short" "HEAD")
                             "\n\n2. [note] the whole Review\n   Never sent.\n"))))))

(ert-deftest revu-settle-an-edit-keeps-it-settled-and-unsettling-copies-it ()
  "Editing a settled Annotation leaves it settled; unsettled, W copies it.
Only S clears settled, and the edit cleared the sent mark."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "First.")
      (revu-hand-off)
      (revu-fixture-goto-line-matching "^ +First\\.$")
      (revu-annotate-settle)
      (revu-fixture-goto-line-matching "^ *note #1 settled")
      (revu-annotate-edit "First, said better.")
      (should (stringp (car (revu-settle-test--settled root "worktree"))))
      (should-not (revu-hand-off))
      (revu-fixture-goto-line-matching "^ *note #1 settled")
      (revu-annotate-settle)
      (let ((copied (revu-hand-off)))
        (should (string-match-p "^1\\. \\[note\\] the whole Review\n +First, said better\\.$"
                                (substring copied
                                           (1+ (string-search "\n\n" copied)))))))))

(ert-deftest revu-settle-says-every-unsettled-one-was-handed-over ()
  "W says every Annotation not settled has been handed over, when it has."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "Sent.")
      (revu-hand-off)
      (revu-annotate-review "note" "Settled unsent.")
      (revu-fixture-goto-line-matching "^ +Settled unsent\\.$")
      (revu-annotate-settle)
      (let ((said (ert-with-message-capture messages
                    (should-not (revu-hand-off))
                    messages)))
        (should (string-match-p "every Annotation not settled has been handed over"
                                said))))))

(ert-deftest revu-settle-header-counts-settled-and-not-as-not-handed-over ()
  "The header counts settled Annotations, and none of them as not handed over."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "One.")
      (revu-annotate-review "note" "Two.")
      (should (string-match-p "^Annotations: 2 (2 notes), 2 not handed over$"
                              (revu-fixture-render)))
      (revu-fixture-goto-line-matching "^ +One\\.$")
      (revu-annotate-settle)
      (should (string-match-p
               "^Annotations: 2 (2 notes), 1 not handed over, 1 settled$"
               (revu-fixture-render))))))

(ert-deftest revu-settle-with-nothing-but-settled-annotations-copies-nothing ()
  "W says every Annotation is settled, and E deletes its earlier Export."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^\\+beta two staged$")
      (revu-annotate-line "note" "Only one.")
      (should (revu-export))
      (revu-fixture-goto-line-matching "^ +Only one\\.$")
      (revu-annotate-settle)
      (kill-new "the reviewer's last kill")
      (let ((said (ert-with-message-capture messages
                    (should-not (revu-hand-off))
                    messages)))
        (should (string-match-p "every Annotation is settled" said)))
      (should (equal (current-kill 0) "the reviewer's last kill"))
      (should-not (revu-export))
      (should-not (revu-settle-test--exported root "worktree")))))

(ert-deftest revu-settle-away-from-an-annotation-says-so-and-changes-nothing ()
  "S on a Source line is a user error, and the Sidecar is left as it was."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "One.")
      (let ((before (revu-fixture-sidecar-text root "worktree")))
        (revu-fixture-goto-line-matching "^\\+beta two staged$")
        (should-error (revu-annotate-settle) :type 'user-error)
        (should (equal (revu-fixture-sidecar-text root "worktree") before))))))

(ert-deftest revu-settle-refuses-when-the-sidecar-changed-on-disk ()
  "S checks the write guard: the Sidecar stands and nothing is settled."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "One.")
      (let ((review (revu-fixture-sidecar root "worktree")))
        (revu-settle-test--write-sidecar
         root "worktree" (append review '((agent . "was here")))))
      (let ((before (revu-fixture-sidecar-text root "worktree")))
        (revu-fixture-goto-line-matching "^ +One\\.$")
        (should-error (revu-annotate-settle) :type 'revu-sidecar-changed)
        (should (equal (revu-fixture-sidecar-text root "worktree") before))
        (should-not (string-match-p " settled" (revu-fixture-render)))))))

(ert-deftest revu-settle-a-reply-does-not-settle ()
  "An agent's Reply answers an Annotation and leaves it unsettled."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "question" "Why?")
      (let* ((review (revu-fixture-sidecar root "worktree"))
             (annotations (revu-review-annotations review)))
        (aset annotations 0 (append (aref annotations 0) '((reply . "Because."))))
        (revu-settle-test--write-sidecar root "worktree" review))
      (revu-reload)
      (should (equal (revu-settle-test--settled root "worktree") '(nil)))
      (should (string-match-p "^Annotations: 1 (1 question), 1 answered, 1 not handed over$"
                              (revu-fixture-render))))))

(ert-deftest revu-settle-sidecar-refuses-a-settled-mark-of-the-wrong-type ()
  "A settled mark that is not a string refuses the Sidecar whole."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "One."))
    (let* ((review (revu-fixture-sidecar root "worktree"))
           (annotations (revu-review-annotations review)))
      (aset annotations 0 (append (aref annotations 0) '((settled . 1))))
      (should-error (revu-review-decode (revu-review-encode review))
                    :type 'revu-invalid-sidecar))))

(ert-deftest revu-settle-tells-the-agent-to-leave-it-alone ()
  "The contract an agent writes under says that settling is the reviewer's."
  (should (string-match-p "An Annotation with settled needs nothing more: leave it alone, and do not set or clear settled\\."
                          revu-export-agent-contract)))

(provide 'revu-settle-test)
;;; revu-settle-test.el ends here
