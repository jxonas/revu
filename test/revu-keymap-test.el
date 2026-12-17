;;; revu-keymap-test.el --- Tests for the keymap, evil block and palette  -*- lexical-binding: t; -*-

;;; Commentary:

;; Tests for what a Review is driven by: the canonical keymap over the
;; magit-section natives it is laid on, the guarded evil block, the
;; dispatch palette, and the command that visits a Target.  Keys are
;; asserted by driving them in a review buffer over the fixture
;; repository and reading the result where the reviewer and their agent
;; read it: the Sidecar on disk and the rendered buffer.

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'ert-x)
(require 'magit-section)
(require 'revu)
(require 'revu-fixture)

(defun revu-keymap-test--press (key)
  "Run whatever KEY runs in the current review buffer."
  (let ((command (key-binding (kbd key))))
    (should command)
    (call-interactively command)))

(defun revu-keymap-test--annotations (root name)
  "Return the Annotations the Sidecar called NAME under ROOT holds, as a list."
  (append (revu-review-annotations (revu-fixture-sidecar root name)) nil))

(defmacro revu-keymap-test--answering (kind body &rest forms)
  "Run FORMS with the Kind and body prompts answered by KIND and BODY."
  (declare (indent 2))
  `(cl-letf (((symbol-function 'revu-annotate--read-kind) (lambda () ,kind))
             ((symbol-function 'revu-annotate--read-body)
              (lambda (&optional _initial) ,body)))
     ,@forms))

(defun revu-keymap-test--kill-file-buffers (root)
  "Kill every buffer visiting a file under ROOT."
  (dolist (buffer (buffer-list))
    (when (and (buffer-file-name buffer)
               (string-prefix-p (file-truename root)
                                (file-truename (buffer-file-name buffer))))
      (with-current-buffer buffer (set-buffer-modified-p nil))
      (kill-buffer buffer))))

;;;; The canonical map

(ert-deftest revu-keymap-binds-every-command-of-the-canonical-map ()
  "Each key ADR-0010 names runs the command it names, in a review buffer."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (should (eq (key-binding (kbd "a")) 'revu-annotate))
      (should (eq (key-binding (kbd "e")) 'revu-annotate-edit))
      (should (eq (key-binding (kbd "k")) 'revu-annotate-delete))
      (should (eq (key-binding (kbd "S")) 'revu-annotate-settle))
      (should (eq (key-binding (kbd "r")) 'revu-reviewed-toggle))
      (should (eq (key-binding (kbd "E")) 'revu-export))
      (should (eq (key-binding (kbd "W")) 'revu-hand-off))
      (should (eq (key-binding (kbd "c")) 'revu-since-toggle))
      (should (eq (key-binding (kbd "g")) 'revu-reload))
      (should (eq (key-binding (kbd "u")) 'revu-move-tip))
      (should (eq (key-binding (kbd "RET")) 'revu-visit))
      (should (eq (key-binding (kbd "?")) 'revu-dispatch)))))

(ert-deftest revu-keymap-keeps-the-magit-section-natives ()
  "Folding, walking the tree and burying the buffer are left as they were.
The canonical map is laid on top of magit-section's and `special-mode's,
never in place of them."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (should (eq (key-binding (kbd "TAB")) 'magit-section-toggle))
      (should (eq (key-binding (kbd "<backtab>")) 'magit-section-cycle-global))
      (should (eq (key-binding (kbd "n")) 'magit-section-forward))
      (should (eq (key-binding (kbd "p")) 'magit-section-backward))
      (should (eq (key-binding (kbd "M-n")) 'magit-section-forward-sibling))
      (should (eq (key-binding (kbd "M-p")) 'magit-section-backward-sibling))
      (should (eq (key-binding (kbd "^")) 'magit-section-up))
      (should (eq (key-binding (kbd "1")) 'magit-section-show-level-1))
      (should (eq (key-binding (kbd "2")) 'magit-section-show-level-2))
      (should (eq (key-binding (kbd "3")) 'magit-section-show-level-3))
      (should (eq (key-binding (kbd "4")) 'magit-section-show-level-4))
      (should (eq (key-binding (kbd "q")) 'quit-window))
      (should (eq (key-binding (kbd "SPC")) 'scroll-up-command)))))

(ert-deftest revu-keymap-a-adds-and-k-deletes-an-annotation ()
  "`a' writes an Annotation to the Sidecar and `k' takes it away again."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (revu-keymap-test--answering "question" "Is seven the right one?"
        (revu-keymap-test--press "a"))
      (let ((annotations (revu-keymap-test--annotations root "worktree")))
        (should (equal (length annotations) 1))
        (should (equal (revu-annotation-body (car annotations))
                       "Is seven the right one?")))
      (should (string-match-p "Is seven the right one\\?"
                              (revu-fixture-render)))
      (revu-fixture-goto-line-matching "Is seven the right one")
      (revu-keymap-test--press "k")
      (should (equal (revu-keymap-test--annotations root "worktree") nil))
      (should-not (string-match-p "Is seven the right one\\?"
                                  (revu-fixture-render))))))

(ert-deftest revu-keymap-e-rewrites-the-annotation-body ()
  "`e' rewrites the body of the Annotation point is in."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (revu-annotate-line "note" "First words")
      (revu-fixture-goto-line-matching "First words")
      (revu-keymap-test--answering "note" "Better words"
        (revu-keymap-test--press "e"))
      (let ((annotations (revu-keymap-test--annotations root "worktree")))
        (should (equal (length annotations) 1))
        (should (equal (revu-annotation-body (car annotations))
                       "Better words")))
      (should (string-match-p "Better words" (revu-fixture-render))))))

(ert-deftest revu-keymap-r-marks-the-hunk-reviewed ()
  "`r' writes a Reviewed mark over the hunk point is in."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (revu-keymap-test--press "r")
      (should (equal (length (revu-review-marks
                              (revu-fixture-sidecar root "worktree")))
                     1)))))

(ert-deftest revu-keymap-e-uppercase-exports-the-review ()
  "`E' writes the Review out as revdiff markdown beside the Sidecar."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (revu-annotate-line "note" "Worth a look")
      (revu-keymap-test--press "E")
      (let ((file (expand-file-name ".revu/exports/worktree.md" root)))
        (should (file-regular-p file))
        (should (equal (revu-fixture-file-contents root ".revu/exports/worktree.md")
                       "## alpha.txt:7 (+)\nWorth a look\n"))))))

(ert-deftest revu-keymap-g-reloads-the-source-and-the-sidecar ()
  "`g' reads the Source anew, so what the worktree says now is what renders."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (should-not (string-match-p "alpha two rewritten" (revu-fixture-render)))
      (revu-fixture-write-file
       root "alpha.txt"
       (replace-regexp-in-string "alpha two" "alpha two rewritten"
                                 revu-fixture-alpha-baseline t t))
      (revu-keymap-test--press "g")
      (should (string-match-p "alpha two rewritten" (revu-fixture-render))))))

;;;; Evil

(ert-deftest revu-keymap-leaves-a-vanilla-emacs-alone ()
  "With no evil loaded the guarded block never runs and binds nothing.
`x' and `gr' mean in a review buffer exactly what they meant before, and
deleting an Annotation is on `k' where the canonical map put it.

evil is a test dependency (Eldev), and this is still the vanilla map:
`revu-mode-map' is built when the package loads, before any test file has
required evil, so what it carries is what an Emacs without evil gets."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (should (eq (key-binding (kbd "x")) 'undefined))
      ;; `g' is the reload command outright, not evil's prefix, so there
      ;; is no `gr' or `gj' under it, and no `z' or bracket prefix either.
      (should (eq (keymap-lookup revu-mode-map "g") 'revu-reload))
      (should-not (keymapp (keymap-lookup revu-mode-map "g")))
      (should-not (keymap-lookup revu-mode-map "z"))
      (should-not (keymap-lookup revu-mode-map "["))
      (should-not (keymap-lookup revu-mode-map "C-j"))
      (should (eq (key-binding (kbd "k")) 'revu-annotate-delete)))))

(defun revu-keymap-test--evil-map ()
  "Return a keymap carrying what the evil block binds, with evil stood in for.
The stand-in binds each key of each state into one map, which is enough
to say which command a key runs -- the point of the test is the
conventions, not evil's state machinery."
  (let ((map (make-sparse-keymap)))
    (cl-letf (((symbol-function 'evil-define-key*)
               (lambda (_states keymap &rest bindings)
                 (while bindings
                   (keymap-set keymap (key-description (pop bindings))
                               (pop bindings)))))
              ((symbol-function 'evil-add-command-properties) #'ignore))
      (revu-keymap-bind-evil map))
    map))

(ert-deftest revu-keymap-evil-marking-leaves-the-newline-out-of-a-linewise-selection ()
  "The evil block gives `revu-reviewed-toggle' the `:exclude-newline' property.
Evil widens a `V' selection to the start of the line after the last one
before a command runs; that is the first character of the last section's
body, and a region ending there is no section selection to
`magit-region-sections'.  Without the property, `r' over a run of
headings marks only the section point is on."
  (let ((properties nil))
    (cl-letf (((symbol-function 'evil-define-key*) #'ignore)
              ((symbol-function 'evil-add-command-properties)
               (lambda (command &rest plist)
                 (push (cons command plist) properties))))
      (revu-keymap-bind-evil (make-sparse-keymap)))
    (should (equal (alist-get 'revu-reviewed-toggle properties)
                   '(:exclude-newline t)))))

(ert-deftest revu-keymap-evil-bindings-follow-evil-collection-conventions ()
  "The evil block keeps the mnemonics and moves what evil needs as a motion.
`x' deletes, `gr' reloads, `gj'/`gk' and `C-j'/`C-k' walk sections, `gh'
goes up, the brackets walk siblings and the `z' keys fold -- what
evil-collection does for a magit-section buffer, bound by revu itself."
  (let ((map (revu-keymap-test--evil-map)))
    (should (eq (keymap-lookup map "a") 'revu-annotate))
    (should (eq (keymap-lookup map "e") 'revu-annotate-edit))
    (should (eq (keymap-lookup map "x") 'revu-annotate-delete))
    (should (eq (keymap-lookup map "S") 'revu-annotate-settle))
    (should (eq (keymap-lookup map "r") 'revu-reviewed-toggle))
    (should (eq (keymap-lookup map "E") 'revu-export))
    (should (eq (keymap-lookup map "W") 'revu-hand-off))
    (should (eq (keymap-lookup map "c") 'revu-since-toggle))
    (should (eq (keymap-lookup map "g r") 'revu-reload))
    (should (eq (keymap-lookup map "u") 'revu-move-tip))
    (should (eq (keymap-lookup map "RET") 'revu-visit))
    (should (eq (keymap-lookup map "?") 'revu-dispatch))
    (should (eq (keymap-lookup map "q") 'quit-window))
    (should (eq (keymap-lookup map "g j") 'magit-section-forward))
    (should (eq (keymap-lookup map "g k") 'magit-section-backward))
    (should (eq (keymap-lookup map "C-j") 'magit-section-forward))
    (should (eq (keymap-lookup map "C-k") 'magit-section-backward))
    (should (eq (keymap-lookup map "g h") 'magit-section-up))
    (should (eq (keymap-lookup map "]") 'magit-section-forward-sibling))
    (should (eq (keymap-lookup map "[") 'magit-section-backward-sibling))
    (should (eq (keymap-lookup map "z a") 'magit-section-toggle))
    (should (eq (keymap-lookup map "z o") 'magit-section-show))
    (should (eq (keymap-lookup map "z c") 'magit-section-hide))
    (should (eq (keymap-lookup map "z r") 'magit-section-show-level-4-all))
    ;; `k' is a motion under evil, so deleting moved off it entirely and
    ;; the key stayed a motion.
    (should (eq (keymap-lookup map "k") 'evil-previous-visual-line))))

(ert-deftest revu-keymap-evil-moves-by-visual-line ()
  "`j', `k' and the arrows are the visual-line motions, as in magit.
Why they are is in the docstring of `revu-keymap-bind-evil': the
logical-line motions stop at the fold overlay when they go up onto a
collapsed heading.  What can be checked here is the placement -- that
the four keys run evil's visual motions and nothing else."
  (let ((map (revu-keymap-test--evil-map)))
    (should (eq (keymap-lookup map "j") 'evil-next-visual-line))
    (should (eq (keymap-lookup map "k") 'evil-previous-visual-line))
    (should (eq (keymap-lookup map "<down>") 'evil-next-visual-line))
    (should (eq (keymap-lookup map "<up>") 'evil-previous-visual-line))))

(ert-deftest revu-keymap-leaves-the-line-motions-of-a-vanilla-emacs-alone ()
  "Rebinding evil's `j' and `k' puts nothing on `C-n' and `C-p'.
Those are what a reviewer without evil moves a line by, and neither revu
nor anything it inherits from binds them: they stay the global line
motions, which have always moved by visual line themselves."
  (should-not (keymap-lookup revu-mode-map "C-n"))
  (should-not (keymap-lookup revu-mode-map "C-p"))
  (should-not (keymap-lookup (revu-keymap-test--evil-map) "C-n"))
  (should-not (keymap-lookup (revu-keymap-test--evil-map) "C-p")))

;;;; The palette

(defun revu-keymap-test--palette ()
  "Return the commands `revu-dispatch' offers."
  ;; The layout is read off the symbol in whichever format the transient
  ;; that byte-compiled the palette wrote it in.  The 0.7.2 Emacs 30
  ;; bundles writes a suffix as (LEVEL CLASS PLIST) inside [LEVEL CLASS
  ;; ARGS CHILDREN]; 0.13 writes (CLASS . PLIST) inside [CLASS ARGS
  ;; CHILDREN], under a versioned [2 nil GROUPS].  Both put the command
  ;; right after `:command' in some list, so that is all the walk looks
  ;; for.
  (let ((commands nil))
    (cl-labels ((walk (node)
                  (cond
                   ((vectorp node) (mapc #'walk (append node nil)))
                   ((not (consp node)))
                   ((memq :command node)
                    (push (cadr (memq :command node)) commands))
                   (t (mapc #'walk node)))))
      (walk (get 'revu-dispatch 'transient--layout)))
    (nreverse commands)))

(ert-deftest revu-dispatch-offers-the-whole-command-set ()
  "The palette is complete: every command a Review is driven by is in it."
  (should (equal (sort (revu-keymap-test--palette) #'string<)
                 (sort (list 'revu-annotate
                             'revu-annotate-line
                             'revu-annotate-range
                             'revu-annotate-hunk
                             'revu-annotate-file
                             'revu-annotate-review
                             'revu-annotate-edit
                             'revu-annotate-delete
                             'revu-annotate-settle
                             'revu-reviewed-toggle
                             'revu-reviewed-toggle-hide-reviewed
                             'revu-reviewed-toggle-annotated-only
                             'revu-ignore-toggle
                             'revu-since-toggle
                             'revu-reload
                             'revu-sidecar-path
                             'revu-force-write
                             'revu-export
                             'revu-export-kill
                             'revu-hand-off
                             'revu-visit
                             'revu-rename
                             'revu-move-tip
                             'revu-open
                             'revu-discard
                             ;; Starting a Review is a command a Review is
                             ;; driven by too: story 36 asks the palette to
                             ;; list every command, and the entry commands
                             ;; have no key of their own to be found by.
                             'revu-diff-worktree
                             'revu-diff-since
                             'revu-diff-staged
                             'revu-diff-range
                             'revu-diff-commit
                             'revu-diff-buffer
                             'revu-file)
                       #'string<))))

(ert-deftest revu-dispatch-is-the-only-way-to-five-commands ()
  "Five commands are reachable through `?' alone.
They are force-write, the revdiff copy and the three render filters.
Writing over what an agent wrote is meant to cost a detour, the revdiff
copy is wanted only by revdiff\\='s own tools, and the filters are asked
for too seldom to be worth a letter (ADR-0010)."
  (let ((evil (revu-keymap-test--evil-map)))
    (dolist (command '(revu-force-write
                       revu-export-kill
                       revu-reviewed-toggle-hide-reviewed
                       revu-reviewed-toggle-annotated-only
                       revu-ignore-toggle))
      (should (memq command (revu-keymap-test--palette)))
      (should-not (where-is-internal command (list revu-mode-map)))
      (should-not (where-is-internal command (list evil))))))

;;;; Visiting a Target

(ert-deftest revu-visit-goes-to-the-line-the-annotation-is-on ()
  "`RET' on an Annotation opens its file with point on the line it is about."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-worktree nil "worktree")
          (revu-fixture-goto-line-matching
           "^\\+alpha seven in the worktree$")
          (revu-annotate-line "note" "Right here")
          (revu-fixture-goto-line-matching "Right here")
          (revu-keymap-test--press "RET")
          (should (equal (file-truename (buffer-file-name))
                         (file-truename (expand-file-name "alpha.txt" root))))
          (should (equal (line-number-at-pos) 7)))
      (revu-keymap-test--kill-file-buffers root))))

(ert-deftest revu-visit-follows-an-anchor-that-moved ()
  "`RET' goes to where the Anchor was re-located, not to the recorded number.
The line is what the reviewer wrote about; the number it had is not."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-worktree nil "worktree")
          (revu-fixture-goto-line-matching
           "^\\+alpha seven in the worktree$")
          (revu-annotate-line "note" "Follow me")
          ;; Two lines put in above it push the anchored line down.
          (revu-fixture-write-file
           root "alpha.txt"
           (concat "alpha zero\nalpha minus one\n"
                   (replace-regexp-in-string
                    "alpha seven" "alpha seven in the worktree"
                    revu-fixture-alpha-baseline t t)))
          (revu-fixture-goto-line-matching "Follow me")
          (revu-keymap-test--press "RET")
          (should (equal (file-truename (buffer-file-name))
                         (file-truename (expand-file-name "alpha.txt" root))))
          (should (equal (line-number-at-pos) 9)))
      (revu-keymap-test--kill-file-buffers root))))

(ert-deftest revu-visit-stays-put-on-an-orphaned-anchor ()
  "An Anchor that was not found again is not guessed at: point does not move."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-worktree nil "worktree")
          (revu-fixture-goto-line-matching
           "^\\+alpha seven in the worktree$")
          (revu-annotate-line "note" "Gone tomorrow")
          (revu-fixture-write-file root "alpha.txt"
                                   "nothing\nof\nthe\nold\nfile\nis\nleft\n")
          (revu-fixture-goto-line-matching "Gone tomorrow")
          (let ((buffer (current-buffer))
                (start (point))
                (said (ert-with-message-capture said
                        (revu-keymap-test--press "RET")
                        said)))
            (should (string-match-p "staying put" said))
            (should (eq (current-buffer) buffer))
            (should (equal (point) start))))
      (revu-keymap-test--kill-file-buffers root))))

(ert-deftest revu-visit-stays-put-on-a-removed-line ()
  "A line the diff removed is in no file to go to, and `RET' says so."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-worktree nil "worktree")
          (revu-fixture-goto-line-matching "^-alpha seven$")
          (revu-annotate-line "note" "Why did this go?")
          (revu-fixture-goto-line-matching "Why did this go")
          (let ((buffer (current-buffer))
                (start (point))
                (said (ert-with-message-capture said
                        (revu-keymap-test--press "RET")
                        said)))
            (should (string-match-p "staying put" said))
            (should (eq (current-buffer) buffer))
            (should (equal (point) start))))
      (revu-keymap-test--kill-file-buffers root))))

(ert-deftest revu-visit-goes-to-the-source-line-point-is-on ()
  "`RET' on a line of the Source itself opens the file at that line."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-worktree nil "worktree")
          (revu-fixture-goto-line-matching
           "^\\+alpha seven in the worktree$")
          (revu-keymap-test--press "RET")
          (should (equal (file-truename (buffer-file-name))
                         (file-truename (expand-file-name "alpha.txt" root))))
          (should (equal (line-number-at-pos) 7)))
      (revu-keymap-test--kill-file-buffers root))))

(ert-deftest revu-visit-and-reviewed-do-not-depend-on-the-line-number-prefix ()
  "With numbers drawn, `RET' and `r' land exactly where they do without them.
The prefix is a view: both commands read the `revu-target' the line
carries, so turning `revu-line-numbers' on changes what the reviewer
sees and nothing else (ADR-0011)."
  (revu-fixture-in-repo root
    (unwind-protect
        (let ((revu-line-numbers t)
              (line "^ +7 \\+alpha seven in the worktree$"))
          (with-current-buffer (revu-diff-worktree nil "worktree")
            (revu-fixture-goto-line-matching line)
            (revu-keymap-test--press "r")
            (let ((marks (append (revu-review-marks
                                  (revu-fixture-sidecar root "worktree"))
                                 nil)))
              (should (equal (mapcar #'revu-mark-path marks) '("alpha.txt")))))
          (with-current-buffer (revu-buffer-name "worktree")
            (revu-fixture-goto-line-matching line)
            (revu-keymap-test--press "RET")
            (should (equal (file-truename (buffer-file-name))
                           (file-truename (expand-file-name "alpha.txt" root))))
            (should (equal (line-number-at-pos) 7))))
      (revu-keymap-test--kill-file-buffers root))))

;;;; Visiting from a range

(defun revu-keymap-test--shift-on-disk (root revision file path)
  "Write REVISION\\='s FILE to PATH under ROOT with two lines above it.
REVISION \"\" reads FILE from the index."
  (revu-fixture-write-file
   root path
   (concat "a new first line\na new second line\n"
           (revu-diff-show-file root revision file))))

(ert-deftest revu-visit-re-locates-a-range-line-on-disk ()
  "`RET' on a range's line lands on that line in the file on disk.
The head has it on line 3; the disk, with two lines put in above, on 5."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-range "main" "feature" "main..feature")
          (revu-keymap-test--shift-on-disk root "feature" "alpha.txt" "alpha.txt")
          (revu-fixture-goto-line-matching "^\\+alpha three on feature$")
          (revu-keymap-test--press "RET")
          (should (equal (file-truename (buffer-file-name))
                         (file-truename (expand-file-name "alpha.txt" root))))
          (should (equal (line-number-at-pos) 5)))
      (revu-keymap-test--kill-file-buffers root))))

(ert-deftest revu-visit-re-locates-a-range-annotation-on-disk ()
  "`RET' on a range's Annotation lands on its line in the file on disk."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-range "main" "feature" "main..feature")
          (revu-fixture-goto-line-matching "^\\+alpha three on feature$")
          (revu-annotate-line "note" "Follow me")
          (revu-keymap-test--shift-on-disk root "feature" "alpha.txt" "alpha.txt")
          (revu-fixture-goto-line-matching "Follow me")
          (revu-keymap-test--press "RET")
          (should (equal (file-truename (buffer-file-name))
                         (file-truename (expand-file-name "alpha.txt" root))))
          (should (equal (line-number-at-pos) 5)))
      (revu-keymap-test--kill-file-buffers root))))

(ert-deftest revu-visit-follows-a-range-file-renamed-on-disk ()
  "`RET' on a range's line follows a rename made on disk since the head."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-range "main" "feature" "main..feature")
          (revu-fixture-git-output root "mv" "alpha.txt" "alpha-moved.txt")
          (revu-keymap-test--shift-on-disk root "feature" "alpha.txt" "alpha-moved.txt")
          (revu-fixture-git-output root "add" "alpha-moved.txt")
          (revu-fixture-goto-line-matching "^\\+alpha three on feature$")
          (revu-keymap-test--press "RET")
          (should (equal (file-truename (buffer-file-name))
                         (file-truename
                          (expand-file-name "alpha-moved.txt" root))))
          (should (equal (line-number-at-pos) 5)))
      (revu-keymap-test--kill-file-buffers root))))

(ert-deftest revu-visit-stays-put-on-a-range-line-the-disk-lacks ()
  "`RET' on a range's line the file on disk does not hold says so.
Landing on the head's line number would put point on another line."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-range "main" "feature" "main..feature")
          (revu-fixture-write-file root "alpha.txt"
                                   "nothing\nof\nthe\nold\nfile\nis\nleft\n")
          (revu-fixture-goto-line-matching "^\\+alpha three on feature$")
          (let ((buffer (current-buffer))
                (start (point))
                (said (ert-with-message-capture said
                        (revu-keymap-test--press "RET")
                        said)))
            (should (string-match-p "not in the file on disk; staying put"
                                    said))
            (should (eq (current-buffer) buffer))
            (should (equal (point) start))))
      (revu-keymap-test--kill-file-buffers root))))

(ert-deftest revu-visit-opens-a-range-file-annotation-at-its-first-line ()
  "`RET' on a range's whole-file Annotation opens the file on disk.
A whole-file Target has no line to re-locate, so the file opens at its
first line even when that line is not the head's."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-range "main" "feature" "main..feature")
          (revu-fixture-goto-line-matching "^\\+alpha three on feature$")
          (revu-annotate-file "note" "The whole file")
          (revu-keymap-test--shift-on-disk root "feature" "alpha.txt" "alpha.txt")
          (revu-fixture-goto-line-matching "The whole file")
          (revu-keymap-test--press "RET")
          (should (equal (file-truename (buffer-file-name))
                         (file-truename (expand-file-name "alpha.txt" root))))
          (should (equal (line-number-at-pos) 1)))
      (revu-keymap-test--kill-file-buffers root))))

;;;; Visiting from a staged Review

(ert-deftest revu-visit-re-locates-a-staged-line-on-disk ()
  "`RET' on a staged line lands on that line in the file on disk.
The index has it on line 2; the disk, with two unstaged lines above, on 4."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-staged "staged")
          (revu-keymap-test--shift-on-disk root "" "beta.txt" "beta.txt")
          (revu-fixture-goto-line-matching "^\\+beta two staged$")
          (revu-keymap-test--press "RET")
          (should (equal (file-truename (buffer-file-name))
                         (file-truename (expand-file-name "beta.txt" root))))
          (should (equal (line-number-at-pos) 4)))
      (revu-keymap-test--kill-file-buffers root))))

(ert-deftest revu-visit-re-locates-a-staged-annotation-on-disk ()
  "`RET' on a staged Annotation lands on its line in the file on disk."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-staged "staged")
          (revu-fixture-goto-line-matching "^\\+beta two staged$")
          (revu-annotate-line "note" "Follow me")
          (revu-keymap-test--shift-on-disk root "" "beta.txt" "beta.txt")
          (revu-reload)
          (revu-fixture-goto-line-matching "Follow me")
          (revu-keymap-test--press "RET")
          (should (equal (file-truename (buffer-file-name))
                         (file-truename (expand-file-name "beta.txt" root))))
          (should (equal (line-number-at-pos) 4)))
      (revu-keymap-test--kill-file-buffers root))))

(ert-deftest revu-visit-stays-put-on-a-staged-line-the-disk-lacks ()
  "`RET' on a staged line the file on disk does not hold says so."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-staged "staged")
          (revu-fixture-write-file root "beta.txt"
                                   "nothing\nof\nthe\nold\nfile\nis\nleft\n")
          (revu-fixture-goto-line-matching "^\\+beta two staged$")
          (let ((buffer (current-buffer))
                (start (point))
                (said (ert-with-message-capture said
                        (revu-keymap-test--press "RET")
                        said)))
            (should (string-match-p "not in the file on disk; staying put"
                                    said))
            (should (eq (current-buffer) buffer))
            (should (equal (point) start))))
      (revu-keymap-test--kill-file-buffers root))))

(ert-deftest revu-visit-follows-a-staged-file-renamed-to-an-intent-to-add-path ()
  "`RET' on a staged line follows a rename the index sees.
After `git add -N' on the new name, git pairs the two between the index
and the worktree (ADR-0003\\='s staged amendment)."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-staged "staged")
          (revu-keymap-test--shift-on-disk root "" "beta.txt" "beta-moved.txt")
          (delete-file (expand-file-name "beta.txt" root))
          (revu-fixture-git-output root "add" "-N" "beta-moved.txt")
          (revu-fixture-goto-line-matching "^\\+beta two staged$")
          (revu-keymap-test--press "RET")
          (should (equal (file-truename (buffer-file-name))
                         (file-truename
                          (expand-file-name "beta-moved.txt" root))))
          (should (equal (line-number-at-pos) 4)))
      (revu-keymap-test--kill-file-buffers root))))

(ert-deftest revu-visit-says-a-staged-file-moved-with-plain-mv-is-gone ()
  "`RET' on a staged line of a file moved with `mv' says the file is gone.
The new name is not in the index, so git sees no rename to follow."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-staged "staged")
          (rename-file (expand-file-name "beta.txt" root)
                       (expand-file-name "beta-moved.txt" root))
          (revu-fixture-goto-line-matching "^\\+beta two staged$")
          (let ((buffer (current-buffer))
                (said (ert-with-message-capture said
                        (revu-keymap-test--press "RET")
                        said)))
            (should (string-match-p "There is no beta.txt to visit any more"
                                    said))
            (should (eq (current-buffer) buffer))))
      (revu-keymap-test--kill-file-buffers root))))

(provide 'revu-keymap-test)
;;; revu-keymap-test.el ends here
