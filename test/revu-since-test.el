;;; revu-since-test.el --- Tests for what is new since the Hand-off  -*- lexical-binding: t; -*-

;;; Commentary:

;; The tests open a Review over the fixture repository, hand it off
;; with `W', change what the Source holds, and look at what the reviewer
;; sees: the mark in front of each line, the word on each hunk heading,
;; the header, and the files under .revu.

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'revu)
(require 'revu-fixture)

(defun revu-since-test--hand-off ()
  "Add an Annotation on the Review and hand it off, as the reviewer does."
  (revu-annotate-review "note" "Look again.")
  (revu-hand-off))

(defun revu-since-test--marked ()
  "Return the text of every source line the buffer marks as new."
  (let ((found nil))
    (save-excursion
      (goto-char (point-min))
      (while (not (eobp))
        (when (and (get-text-property (point) 'revu-target)
                   (equal (get-text-property (point) 'line-prefix)
                          revu-render-new-glyph))
          (push (buffer-substring-no-properties (point) (line-end-position))
                found))
        (forward-line 1)))
    (nreverse found)))

(defun revu-since-test--prefixed-p ()
  "Return non-nil when any line of the buffer carries a line prefix."
  (text-property-not-all (point-min) (point-max) 'line-prefix nil))

(defun revu-since-test--headings (path)
  "Return the heading text of each hunk of PATH, as the reviewer reads it."
  (mapcar (lambda (section)
            (buffer-substring-no-properties
             (oref section start)
             (save-excursion (goto-char (oref section start))
                             (line-end-position))))
          (revu-fixture-hunk-sections path)))

(defun revu-since-test--line (label)
  "Return the header line LABEL opens, without its label, or nil."
  (save-excursion
    (goto-char (point-min))
    (when (re-search-forward (format "^%s: *\\(.*\\)$" label) nil t)
      (match-string-no-properties 1))))

(defun revu-since-test--saved (root name)
  "Return the diff kept at the last Hand-off of the Review NAME, or nil."
  (let ((file (expand-file-name (format ".revu/hand-offs/%s.diff" name) root)))
    (when (file-exists-p file)
      (revu-fixture-file-contents root (file-relative-name file root)))))

(defun revu-since-test--said (command)
  "Call COMMAND and return every message it showed, oldest first."
  (let (said)
    (cl-letf (((symbol-function 'message)
               (lambda (format &rest args)
                 (when format
                   (push (apply #'format-message format args) said)))))
      (funcall command))
    (nreverse said)))

(defun revu-since-test--open (root)
  "Open the worktree Review of ROOT, whatever buffer is current.
Killing a review buffer leaves another buffer current, whose directory
may be in no fixture at all."
  (let ((default-directory root))
    (revu-diff-worktree nil "worktree")))

(defun revu-since-test--alpha (&rest replacements)
  "Return the alpha baseline with each (FROM . TO) of REPLACEMENTS applied."
  (let ((text revu-fixture-alpha-baseline))
    (pcase-dolist (`(,from . ,to) replacements)
      (setq text (replace-regexp-in-string (regexp-quote from) to text t t)))
    text))

(defun revu-since-test--commit-beta (root)
  "Point feature in ROOT at a commit on it that changes beta.txt.
The tree is built in an index of its own, so the fixture\\='s worktree,
index and checked-out branch stay as they are."
  (let* ((index (make-temp-file "revu-index-"))
         (process-environment (cons (concat "GIT_INDEX_FILE=" index)
                                    process-environment)))
    (unwind-protect
        (let ((blob (with-temp-buffer
                      (insert "beta one\nbeta two on feature\nbeta three\n")
                      (let ((default-directory root))
                        (call-process-region (point-min) (point-max) "git"
                                             t t nil "hash-object" "-w" "--stdin"))
                      (string-trim (buffer-string)))))
          (revu-fixture-git-output root "read-tree" "feature")
          (revu-fixture-git-output root "update-index" "--add" "--cacheinfo"
                                   (format "100644,%s,beta.txt" blob))
          (revu-fixture-git-output
           root "update-ref" "refs/heads/feature"
           (revu-fixture-git-output root "commit-tree"
                                    (revu-fixture-git-output root "write-tree")
                                    "-p" "feature" "-m" "Change beta")))
      (delete-file index))))

;;;; Lines and hunks

(ert-deftest revu-since-marks-a-line-added-inside-a-handed-off-hunk ()
  "A line added inside a hunk after W is marked, and only that line.
Its hunk says it changed, and the lines the Hand-off already had are
drawn as they were, with a blank prefix that keeps them aligned."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-since-test--hand-off)
      (should-not (revu-since-test--marked))
      (revu-fixture-write-file
       root "alpha.txt"
       (revu-since-test--alpha
        '("alpha seven\n" . "alpha seven in the worktree\nalpha seven and a half\n")))
      (revu-reload)
      (should (equal (revu-since-test--marked) '("+alpha seven and a half")))
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (should (equal (get-text-property (point) 'line-prefix) " "))
      (should (equal (get-text-property (point) 'revu-target)
                     '("alpha.txt" 7 "added")))
      (should (string-match-p "  changed\\'"
                              (car (revu-since-test--headings "alpha.txt"))))
      (should-not (string-match-p "changed\\|new"
                                  (car (revu-since-test--headings "beta.txt")))))))

(ert-deftest revu-since-marks-only-the-edit-when-git-regroups-a-hunk ()
  "An edit to a context line between two changes marks only that line.
Git then writes every removed line of the hunk before every added one,
which is not the order the Hand-off had them in."
  (revu-fixture-in-repo root
    (revu-fixture-write-file
     root "alpha.txt"
     (revu-since-test--alpha '("alpha four\n" . "alpha four changed\n")
                             '("alpha six\n" . "alpha six changed\n")))
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-since-test--hand-off)
      (revu-fixture-write-file
       root "alpha.txt"
       (revu-since-test--alpha '("alpha four\n" . "alpha four changed\n")
                               '("alpha five\n" . "alpha five changed\n")
                               '("alpha six\n" . "alpha six changed\n")))
      (revu-reload)
      (should (equal (revu-since-test--marked)
                     '("-alpha five" "+alpha five changed"))))))

(ert-deftest revu-since-follows-a-rename-staged-after-the-hand-off ()
  "A file moved and then staged as a rename keeps the lines it had."
  (revu-fixture-in-repo root
    (revu-fixture-git-output root "checkout" "--" "alpha.txt")
    (rename-file (expand-file-name "alpha.txt" root)
                 (expand-file-name "alpha-moved.txt" root))
    (revu-fixture-write-file
     root "alpha-moved.txt"
     (revu-since-test--alpha '("alpha two\n" . "alpha two moved\n")))
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-since-test--hand-off)
      (revu-fixture-git-output root "add" "-A" "alpha.txt" "alpha-moved.txt")
      (revu-reload)
      (should (revu-fixture-hunk-sections "alpha-moved.txt"))
      (should-not (revu-since-test--marked)))))

(ert-deftest revu-since-keeps-a-shifted-hunk-unchanged ()
  "A hunk that only moved in the file is unchanged; one that lost a line changed."
  (revu-fixture-in-repo root
    (revu-fixture-two-hunk-alpha root "alpha one and a half")
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-since-test--hand-off)
      ;; The first hunk loses its extra line, which moves the second up.
      (revu-fixture-two-hunk-alpha root)
      (revu-reload)
      (should-not (revu-since-test--marked))
      (let ((headings (revu-since-test--headings "alpha.txt")))
        (should (string-match-p "  changed\\'" (nth 0 headings)))
        (should-not (string-match-p "changed\\|new" (nth 1 headings))))
      (should (equal (revu-since-test--line "Hand-off") "1 hunk: 1 changed")))))

(ert-deftest revu-since-header-counts-changed-new-and-gone-hunks ()
  "The header counts the hunks in each state, and says nothing before a Hand-off."
  (revu-fixture-in-repo root
    (revu-fixture-two-hunk-alpha root)
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (should-not (revu-since-test--line "Hand-off"))
      (should-not (revu-since-test--prefixed-p))
      (revu-since-test--hand-off)
      (should (equal (revu-since-test--line "Hand-off") "no hunk changed"))
      (revu-fixture-write-file
       root "alpha.txt"
       (revu-since-test--alpha '("alpha one\n" . "alpha one changed again\n")))
      (revu-fixture-write-file root "README.md"
                               "# Fixture\n\nTouched at last.\n")
      (revu-reload)
      (should (equal (revu-since-test--line "Hand-off")
                     "3 hunks: 1 changed \N{MIDDLE DOT} 1 new \N{MIDDLE DOT} 1 gone"))
      (should (equal (revu-since-test--marked)
                     '("-Untouched by any diff." "+Touched at last."
                       "+alpha one changed again")))
      (should (string-match-p "  new\\'"
                              (car (revu-since-test--headings "README.md")))))))

(ert-deftest revu-since-header-leaves-out-hidden-ignored-paths ()
  "A hidden Ignored path is out of the Hand-off count, as of every figure."
  (revu-fixture-in-repo root
    (revu-fixture-write-file root ".review/ignore" "README.md\n")
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-since-test--hand-off)
      (revu-fixture-write-file root "README.md" "# Fixture\n\nTouched at last.\n")
      (revu-reload)
      (should (equal (revu-since-test--line "Hand-off") "no hunk changed")))))

(ert-deftest revu-since-compares-merged-hunks-repeats-renames-and-untracked ()
  "Two hunks merged into one, repeated lines, a rename and an untracked file."
  (revu-fixture-in-repo root
    (revu-fixture-two-hunk-alpha root)
    (revu-fixture-write-file root "repeat.txt" "same\nsame\n")
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-since-test--hand-off)
      ;; A change between the two hunks of alpha merges them into one.
      (revu-fixture-write-file
       root "alpha.txt"
       (revu-since-test--alpha '("alpha one\n" . "alpha one changed\n")
                               '("alpha five\n" . "alpha five changed\n")
                               '("alpha ten\n" . "alpha ten changed\n")))
      ;; A third identical line: two of the three have a partner.
      (revu-fixture-write-file root "repeat.txt" "same\nsame\nsame\n")
      ;; An untracked file no Hand-off saw.
      (revu-fixture-write-file root "fresh.txt" "fresh one\n")
      (revu-reload)
      (should (equal (length (revu-fixture-hunk-sections "alpha.txt")) 1))
      (should (string-match-p "  changed\\'"
                              (car (revu-since-test--headings "alpha.txt"))))
      (should (equal (revu-since-test--marked)
                     '("-alpha five" "+alpha five changed" "+fresh one"
                       "+same")))
      (should (string-match-p "  changed\\'"
                              (car (revu-since-test--headings "repeat.txt"))))
      (should (string-match-p "  new\\'"
                              (car (revu-since-test--headings "fresh.txt"))))
      (should (equal (revu-since-test--line "Hand-off")
                     "3 hunks: 2 changed \N{MIDDLE DOT} 1 new"))
      ;; Renaming alpha keeps its hunk: the pair follows the old path.
      (revu-since-test--hand-off)
      (revu-fixture-git-output root "mv" "alpha.txt" "alpha-renamed.txt")
      (revu-reload)
      (should (revu-fixture-hunk-sections "alpha-renamed.txt"))
      (should-not (revu-since-test--marked))
      (should (equal (revu-since-test--line "Hand-off") "no hunk changed")))))

;;;; Every kind of Review that keeps a diff

(ert-deftest revu-since-marks-what-is-staged-after-the-hand-off ()
  "A staged Review marks the lines staged after the Hand-off."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-staged)
      (revu-since-test--hand-off)
      (revu-fixture-write-file root "beta.txt"
                               "beta one\nbeta two staged\nbeta three staged\n")
      (revu-fixture-git-output root "add" "beta.txt")
      (revu-reload)
      (should (equal (revu-since-test--marked)
                     '("-beta three" "+beta three staged"))))))

(ert-deftest revu-since-survives-reloads-a-tip-move-and-reopening ()
  "A range keeps comparing with the Hand-off through u, reloads and reopening."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-range "main" "feature")
      (revu-since-test--hand-off)
      (revu-since-test--commit-beta root)
      (revu-move-tip)
      (dotimes (_ 3)
        (revu-reload)
        (should (equal (revu-since-test--marked)
                       '("-beta two" "+beta two on feature")))
        (should (equal (revu-since-test--line "Hand-off") "1 hunk: 1 new"))))
    (kill-buffer (revu-buffer-name "main..feature"))
    (with-current-buffer (let ((default-directory root))
                          (revu-open "main..feature"))
      (should (equal (revu-since-test--marked)
                     '("-beta two" "+beta two on feature"))))))

(ert-deftest revu-since-keeps-no-diff-for-a-patch-or-a-plain-file ()
  "A Hand-off of a pasted diff or a plain file keeps no diff and marks nothing."
  (revu-fixture-in-repo root
    (with-temp-buffer
      (insert (revu-diff-worktree-text root "HEAD"))
      (with-current-buffer (revu-diff-buffer (current-buffer) "pasted")
        (revu-since-test--hand-off)
        (should-not (revu-since-test--line "Hand-off"))
        (should-not (revu-since-test--prefixed-p))))
    (revu-file (expand-file-name "README.md" root) "plain")
    (with-current-buffer (revu-buffer-name "plain")
      (revu-since-test--hand-off)
      (should-not (revu-since-test--line "Hand-off")))
    (should-not (file-exists-p (expand-file-name ".revu/hand-offs" root)))))

;;;; The diff kept beside the Sidecar

(ert-deftest revu-since-says-once-when-the-kept-diff-is-missing-or-unreadable ()
  "A missing or unreadable kept diff is said once, and nothing is compared."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-since-test--hand-off))
    (kill-buffer (revu-buffer-name "worktree"))
    (delete-file (expand-file-name ".revu/hand-offs/worktree.diff" root))
    (let ((said (revu-since-test--said (lambda () (revu-since-test--open root)))))
      (should (equal (car (last said))
                     "No diff was kept at the last Hand-off of worktree; \
nothing to compare with until the next one")))
    (with-current-buffer (revu-buffer-name "worktree")
      (should-not (revu-since-test--line "Hand-off"))
      (should-not (revu-since-test--prefixed-p))
      (should-not (seq-some (lambda (said) (string-match-p "Hand-off" said))
                            (revu-since-test--said #'revu-reload))))
    (kill-buffer (revu-buffer-name "worktree"))
    (revu-fixture-write-file root ".revu/hand-offs/worktree.diff" "not a diff\n")
    (let ((said (revu-since-test--said (lambda () (revu-since-test--open root)))))
      (should (string-match-p "cannot be read" (car (last said)))))
    (with-current-buffer (revu-buffer-name "worktree")
      (should-not (revu-since-test--line "Hand-off")))
    (kill-buffer (revu-buffer-name "worktree"))
    (revu-fixture-write-file root ".revu/hand-offs/worktree.diff" "\n\n")
    (let ((said (revu-since-test--said (lambda () (revu-since-test--open root)))))
      (should (string-match-p "cannot be read" (car (last said)))))
    (with-current-buffer (revu-buffer-name "worktree")
      (should-not (revu-since-test--line "Hand-off"))
      (should-not (revu-since-test--prefixed-p)))))

(ert-deftest revu-since-rename-moves-the-kept-diff-and-discard-deletes-it ()
  "The kept diff follows a rename, blocks one onto its name, and goes on discard."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-since-test--hand-off)
      (let ((saved (revu-since-test--saved root "worktree")))
        (should saved)
        (revu-fixture-write-file root ".revu/hand-offs/taken.diff" "")
        (should-error (revu-rename "taken") :type 'user-error)
        (revu-rename "kept")
        (should-not (revu-since-test--saved root "worktree"))
        (should (equal (revu-since-test--saved root "kept") saved))
        (revu-discard)
        (should-not (revu-since-test--saved root "kept"))))))

(ert-deftest revu-since-w-refuses-and-keeps-the-diff-when-the-sidecar-changed ()
  "With the Sidecar changed on disk, W keeps the diff as it was, or writes none."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-annotate-review "note" "First.")
      (revu-fixture-write-file root ".revu/reviews/worktree.json"
                               (concat (revu-fixture-sidecar-text root "worktree")
                                       " "))
      (should-error (revu-hand-off) :type 'revu-sidecar-changed)
      (should-not (revu-since-test--saved root "worktree"))
      (revu-reload)
      (revu-hand-off)
      (let ((saved (revu-since-test--saved root "worktree")))
        (revu-fixture-write-file root "README.md" "# Changed\n")
        (revu-reload)
        (revu-annotate-review "note" "Second.")
        (revu-fixture-write-file root ".revu/reviews/worktree.json"
                                 (concat (revu-fixture-sidecar-text root "worktree")
                                         " "))
        (should-error (revu-hand-off) :type 'revu-sidecar-changed)
        (should (equal (revu-since-test--saved root "worktree") saved))))))

(ert-deftest revu-since-kept-diff-reads-back-as-the-diff-drawn ()
  "The kept diff reads back as the diff the buffer drew, renames and all."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-since-test--hand-off)
      (should (equal (revu-diff-parse (revu-since-test--saved root "worktree"))
                     revu--files)))))

;;;; A marked line is a line like any other

(ert-deftest revu-since-marked-lines-annotate-visit-and-copy-as-any-other ()
  "Annotating, visiting and copying on a marked line work as on any other."
  (revu-fixture-in-repo root
    (unwind-protect
        (with-current-buffer (revu-diff-worktree nil "worktree")
          (revu-since-test--hand-off)
          (revu-fixture-write-file
           root "alpha.txt"
           (revu-since-test--alpha '("alpha seven\n" . "alpha seven again\n")))
          (revu-reload)
          (should (member "+alpha seven again" (revu-since-test--marked)))
          (revu-fixture-goto-line-matching "^\\+alpha seven again$")
          (kill-ring-save (line-beginning-position) (line-end-position))
          (let ((copied (car kill-ring)))
            (should (equal (substring-no-properties copied)
                           "+alpha seven again"))
            ;; magit-section's filter strips every property a render
            ;; drew, the mark in front of the line among them.
            (should-not (text-properties-at 0 copied))
            (should-not (next-property-change 0 copied)))
          (revu-annotate-line "question" "Why again?")
          (should (equal (revu-hand-off)
                         (concat "Review of worktree vs "
                                 (revu-fixture-git-output root "rev-parse"
                                                          "--short" "HEAD")
                                 "\n\n2. [question] alpha.txt:7\n"
                                 "   > alpha seven again\n"
                                 "   Why again?\n")))
          (revu-fixture-goto-line-matching "^\\+alpha seven again$")
          (call-interactively #'revu-visit)
          (should (equal (file-truename (buffer-file-name))
                         (file-truename (expand-file-name "alpha.txt" root))))
          (should (equal (line-number-at-pos) 7)))
      (dolist (buffer (buffer-list))
        (when (and (buffer-file-name buffer)
                   (string-prefix-p (file-truename root)
                                    (file-truename (buffer-file-name buffer))))
          (kill-buffer buffer))))))

;;;; Showing only what changed

(defun revu-since-test--files ()
  "Return the path of every file the buffer renders, in render order."
  (mapcar (lambda (section) (oref section value))
          (revu-fixture-sections 'revu-file-section)))

(defun revu-since-test--hunks ()
  "Return the section value of every hunk the buffer renders, in order."
  (mapcar (lambda (section) (oref section value))
          (revu-fixture-sections 'revu-hunk-section)))

(defun revu-since-test--header ()
  "Return the header\\='s text, as the reviewer reads it."
  (let ((section (car (revu-fixture-sections 'revu-header-section))))
    (buffer-substring-no-properties (oref section start) (oref section end))))

(ert-deftest revu-since-c-leaves-only-what-changed-and-c-again-restores ()
  "c keeps the hunks new or changed since the Hand-off and those holding an
Annotation not yet settled, and hides the rest; c again shows them all.
A settled Annotation keeps nothing, and the filter is never saved."
  (revu-fixture-in-repo root
    (revu-fixture-two-hunk-alpha root)
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^\\+alpha ten changed$")
      (revu-annotate-line "question" "Why ten?")
      (revu-since-test--hand-off)
      (revu-fixture-write-file
       root "alpha.txt"
       (revu-since-test--alpha '("alpha one\n" . "alpha one changed again\n")
                               '("alpha ten\n" . "alpha ten changed\n")))
      (revu-reload)
      (let ((files (revu-since-test--files))
            (hunks (revu-since-test--hunks)))
        (should (equal (length hunks) 4))
        (should (equal (revu-since-test--said
                        (keymap-lookup revu-mode-map "c"))
                       '("Hunks unchanged since the Hand-off are hidden")))
        ;; The first hunk changed, the second holds the question.
        (should (equal (revu-since-test--files) '("alpha.txt")))
        (should (equal (length (revu-since-test--hunks)) 2))
        ;; A reload keeps the filter on.
        (revu-reload)
        (should (equal (revu-since-test--files) '("alpha.txt")))
        ;; Settled, the question keeps its hunk no longer.
        (revu-fixture-goto-line-matching "^ +Why ten\\?$")
        (revu-annotate-settle)
        (should (equal (length (revu-since-test--hunks)) 1))
        (should (string-match-p "  changed\\'"
                                (car (revu-since-test--headings "alpha.txt"))))
        (should-not (string-match-p "changed_only\\|changed-only"
                                    (revu-fixture-sidecar-text root "worktree")))
        (revu-since-toggle)
        (should (equal (revu-since-test--files) files))
        (should (equal (revu-since-test--hunks) hunks))
        ;; It belongs to the buffer: a reopened Review shows everything.
        (revu-since-toggle)
        (kill-buffer)
        (with-current-buffer (revu-since-test--open root)
          (should-not revu-since-changed-only)
          (should (equal (revu-since-test--files) files)))))))

(ert-deftest revu-since-c-hides-a-file-whole-but-keeps-unsettled-file-annotations ()
  "A file with nothing to show is hidden whole.  An Annotation on a file,
and an orphaned one, keep their file while they are not settled."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-fixture-goto-line-matching "^modified +beta\\.txt$")
      (revu-annotate-file "question" "Why beta?")
      (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
      (revu-annotate-line "change" "About seven")
      (revu-since-test--hand-off)
      ;; An agent rewrites the Anchor of the line Annotation into one no
      ;; file holds, which orphans it under the heading of alpha.txt.
      (let ((file (expand-file-name ".revu/reviews/worktree.json" root)))
        (with-temp-file file
          (insert (thread-last
                    (revu-fixture-sidecar-text root "worktree")
                    (replace-regexp-in-string
                     "alpha \\(four\\|five\\|six\\|seven in the worktree\\|eight\\|nine\\|ten\\)"
                     "never written")
                    (replace-regexp-in-string
                     "\"digest\":\"[0-9a-f]+\""
                     (format "\"digest\":\"%s\"" (make-string 64 ?0)))))))
      (revu-reload)
      (should (string-match-p "change #[0-9]+ touched \\[orphaned\\]"
                              (revu-fixture-render)))
      (revu-since-toggle)
      (should (equal (revu-since-test--files) '("alpha.txt" "beta.txt")))
      (should-not (revu-since-test--hunks))
      (should (string-match-p "Why beta\\?" (revu-fixture-render)))
      (should (string-match-p "About seven" (revu-fixture-render)))
      (revu-fixture-goto-line-matching "^ +Why beta\\?$")
      (revu-annotate-settle)
      (should (equal (revu-since-test--files) '("alpha.txt")))
      (revu-fixture-goto-line-matching "^ +About seven$")
      (revu-annotate-settle)
      (should-not (revu-since-test--files)))))

(ert-deftest revu-since-c-keeps-a-file-without-hunks-only-when-it-differs ()
  "A pure rename the Hand-off had is unchanged; one made since is kept."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-since-test--hand-off)
      (revu-fixture-git-output root "mv" "README.md" "README-moved.md")
      (revu-reload)
      (should (member "delta-renamed.txt" (revu-since-test--files)))
      (revu-since-toggle)
      (should (equal (revu-since-test--files) '("README-moved.md"))))))

(ert-deftest revu-since-c-changes-no-header-figure ()
  "The header reads the same with the filter on and off."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-since-test--hand-off)
      (revu-fixture-write-file root "README.md" "# Fixture\n\nTouched at last.\n")
      (revu-reload)
      (let ((header (revu-since-test--header)))
        (revu-since-toggle)
        (should (equal (revu-since-test--files) '("README.md")))
        (should (equal (revu-since-test--header) header))))))

(ert-deftest revu-since-c-combines-with-the-other-filters ()
  "A hunk shows only when every filter keeps it."
  (revu-fixture-in-repo root
    (revu-fixture-two-hunk-alpha root)
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-since-test--hand-off)
      (revu-fixture-write-file
       root "alpha.txt"
       (revu-since-test--alpha '("alpha one\n" . "alpha one changed again\n")
                               '("alpha ten\n" . "alpha ten changed again\n")))
      (revu-fixture-write-file root "README.md" "# Fixture\n\nTouched at last.\n")
      (revu-reload)
      (revu-since-toggle)
      (should (equal (revu-since-test--files) '("README.md" "alpha.txt")))
      ;; Annotated-only drops the changed hunks with no Annotation.
      (revu-fixture-goto-line-matching "^\\+alpha one changed again$")
      (revu-annotate-line "question" "Why again?")
      (revu-reviewed-toggle-annotated-only)
      (should (equal (revu-since-test--hunks)
                     (list (car (revu-since-test--hunks)))))
      (should (equal (caar (revu-since-test--hunks)) "alpha.txt"))
      (revu-reviewed-toggle-annotated-only)
      ;; Hide-reviewed drops a changed hunk once it is marked.
      (revu-fixture-goto-line-matching "^\\+Touched at last\\.$")
      (revu-reviewed-toggle)
      (revu-reviewed-toggle-hide-reviewed)
      (should (equal (revu-since-test--files) '("alpha.txt")))
      ;; Hiding Ignored paths drops a changed one too.
      (revu-reviewed-toggle-hide-reviewed)
      (revu-fixture-write-file root ".review/ignore" "README.md\n")
      (revu-reload)
      (should-not (member "README.md" (revu-since-test--files))))))

(ert-deftest revu-since-c-before-the-first-hand-off-changes-nothing ()
  "Before the first Hand-off, c says there is nothing to compare with.
A patch Review and a plain-file Review, which keep no diff, say the same."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (let ((text (revu-fixture-render)))
        (should (equal (revu-since-test--said #'revu-since-toggle)
                       '("There is no Hand-off to compare with")))
        (should-not revu-since-changed-only)
        (should (equal (revu-fixture-render) text))))
    (with-temp-buffer
      (insert (revu-diff-worktree-text root "HEAD"))
      (with-current-buffer (revu-diff-buffer (current-buffer) "pasted")
        (revu-since-test--hand-off)
        (should (equal (revu-since-test--said #'revu-since-toggle)
                       '("There is no Hand-off to compare with")))
        (should-not revu-since-changed-only)))
    (revu-file (expand-file-name "README.md" root) "plain")
    (with-current-buffer (revu-buffer-name "plain")
      (revu-since-test--hand-off)
      (should (equal (revu-since-test--said #'revu-since-toggle)
                     '("There is no Hand-off to compare with")))
      (should-not revu-since-changed-only))))

(ert-deftest revu-since-c-keeps-everything-once-the-comparison-is-lost ()
  "With the filter on and the kept diff lost, a reload shows everything,
and c turns the filter off."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (let ((files (revu-since-test--files))
            (hunks (revu-since-test--hunks)))
        (revu-since-test--hand-off)
        (revu-reload)
        (revu-since-toggle)
        (should-not (revu-since-test--hunks))
        (delete-file (expand-file-name ".revu/hand-offs/worktree.diff" root))
        (revu-reload)
        (should revu-since-changed-only)
        (should (equal (revu-since-test--files) files))
        (should (equal (revu-since-test--hunks) hunks))
        (should (equal (revu-since-test--said #'revu-since-toggle)
                       '("Hunks unchanged since the Hand-off are shown")))
        (should-not revu-since-changed-only)))))

(ert-deftest revu-since-c-says-when-nothing-changed ()
  "With nothing changed since the Hand-off, c says so."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-since-test--hand-off)
      (revu-reload)
      (should (equal (revu-since-test--said #'revu-since-toggle)
                     '("Nothing has changed since the Hand-off")))
      (should-not (revu-since-test--hunks)))))

(provide 'revu-since-test)
;;; revu-since-test.el ends here
