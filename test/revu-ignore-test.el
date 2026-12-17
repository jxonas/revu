;;; revu-ignore-test.el --- Tests for hiding Ignored paths  -*- lexical-binding: t; -*-

;;; Commentary:

;; A Review of a diff hides the paths the repository's `.review/ignore'
;; says are not worth reading.  These tests assert on which paths git
;; matches, on what the buffer renders, on the palette toggle and on the
;; header, and that neither the Sidecar nor the Export loses anything.

;;; Code:

(require 'ert)
(require 'revu)
(require 'revu-fixture)

(defun revu-ignore-test--ignore (root &rest patterns)
  "Write PATTERNS as the `.review/ignore' of the repository at ROOT."
  (revu-fixture-write-file root ".review/ignore"
                           (concat (string-join patterns "\n") "\n")))

(defun revu-ignore-test--rendered-p (path)
  "Return non-nil when the current buffer renders a file section for PATH."
  (seq-find (lambda (section) (equal (oref section value) path))
            (revu-fixture-sections 'revu-file-section)))

;;;; Which paths git matches

(ert-deftest revu-ignore-matches-each-path-as-gitignore-would ()
  "A path is matched whether or not git tracks it or the worktree holds it."
  (revu-fixture-in-repo root
    (revu-ignore-test--ignore root "vendor/" "*.lock" "!keep.lock" "/gen.txt")
    (revu-fixture-write-file root "untracked.lock" "u\n")
    (should (equal (sort (revu-diff-ignored-paths
                          root '("vendor/a/b.c" "sub/x.lock" "keep.lock"
                                 "gen.txt" "sub/gen.txt" "alpha.txt"
                                 "untracked.lock" "gamma.txt"))
                         #'string<)
                   '("gen.txt" "sub/x.lock" "untracked.lock" "vendor/a/b.c")))))

(ert-deftest revu-ignore-leaves-the-index-alone-under-a-buffer-environment ()
  "Matching never writes the repository\\='s index.
Not even from a buffer with its own `process-environment', as envrc
leaves every buffer of a project."
  (revu-fixture-in-repo root
    (revu-ignore-test--ignore root "alpha.txt")
    (let ((index (revu-fixture-git-output root "ls-files" "-s")))
      (with-temp-buffer
        (setq-local process-environment (copy-sequence process-environment))
        (should (equal (revu-diff-ignored-paths root '("alpha.txt" "beta.txt"))
                       '("alpha.txt"))))
      (should (equal (revu-fixture-git-output root "ls-files" "-s") index)))))

(ert-deftest revu-ignore-matches-nothing-without-an-ignore-list ()
  "Without `.review/ignore' no path is Ignored, and git is not asked."
  (revu-fixture-in-repo root
    (should-not (revu-diff-ignored-paths root '("alpha.txt")))))

(ert-deftest revu-ignore-matches-nothing-outside-git ()
  "An ignore list outside a repository hides nothing."
  (let ((root (make-temp-file "revu-ignore-" t)))
    (unwind-protect
        (progn
          (revu-ignore-test--ignore root "*.txt")
          (should-not (revu-diff-ignored-paths root '("alpha.txt"))))
      (delete-directory root t))))

;;;; What a Review renders

(ert-deftest revu-ignore-hides-matching-files-by-default ()
  "A file the ignore list matches is absent from a diff Review."
  (revu-fixture-in-repo root
    (revu-ignore-test--ignore root "alpha.txt")
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (should-not (revu-ignore-test--rendered-p "alpha.txt"))
      (should (revu-ignore-test--rendered-p "beta.txt")))))

(ert-deftest revu-ignore-toggle-shows-and-hides-them-again ()
  "The toggle renders the Ignored paths again, and nothing else changes."
  (revu-fixture-in-repo root
    (revu-ignore-test--ignore root "alpha.txt")
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (let ((sidecar (revu-fixture-sidecar-text root "worktree")))
        (revu-ignore-toggle)
        (should (revu-ignore-test--rendered-p "alpha.txt"))
        (revu-ignore-toggle)
        (should-not (revu-ignore-test--rendered-p "alpha.txt"))
        (should (equal (revu-fixture-sidecar-text root "worktree") sidecar))
        (should (equal (revu-review-name (revu-review)) "worktree"))
        (should (equal (buffer-name) (revu-buffer-name "worktree")))))))

(ert-deftest revu-ignore-toggle-survives-a-reload ()
  "A reload reads the files anew and keeps the buffer\\='s choice."
  (revu-fixture-in-repo root
    (revu-ignore-test--ignore root "alpha.txt")
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-ignore-toggle)
      (revu-reload)
      (should (revu-ignore-test--rendered-p "alpha.txt")))))

(ert-deftest revu-ignore-reload-reads-an-edited-list ()
  "The list is read again on reload, so a pattern added since takes effect."
  (revu-fixture-in-repo root
    (revu-ignore-test--ignore root "alpha.txt")
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (should (revu-ignore-test--rendered-p "beta.txt"))
      (revu-ignore-test--ignore root "alpha.txt" "beta.txt")
      (revu-reload)
      (should-not (revu-ignore-test--rendered-p "beta.txt")))))

(ert-deftest revu-ignore-default-is-turned-off-by-the-option ()
  "With `revu-hide-ignored' off a Review opens showing every path."
  (revu-fixture-in-repo root
    (revu-ignore-test--ignore root "alpha.txt")
    (let ((revu-hide-ignored nil))
      (with-current-buffer (revu-diff-worktree nil "worktree")
        (should (revu-ignore-test--rendered-p "alpha.txt"))
        (revu-ignore-toggle)
        (should-not (revu-ignore-test--rendered-p "alpha.txt"))))))

(ert-deftest revu-ignore-matches-renamed-deleted-and-untracked-paths ()
  "A rename is matched by its new path, a deletion by its old one.
An untracked file, which only the worktree holds, is matched too."
  (revu-fixture-in-repo root
    (revu-ignore-test--ignore root "delta*" "gamma.txt" "*.new")
    (revu-fixture-write-file root "fresh.new" "fresh\n")
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (should (revu-ignore-test--rendered-p "beta.txt"))
      (dolist (path '("delta-renamed.txt" "gamma.txt" "fresh.new"))
        (should-not (revu-ignore-test--rendered-p path))))
    (revu-ignore-test--ignore root "delta.txt")
    (with-current-buffer (revu-diff-staged "staged")
      ;; The old path of a rename is not what the diff leaves.
      (should (revu-ignore-test--rendered-p "delta-renamed.txt")))))

(ert-deftest revu-ignore-reads-the-worktree-list-in-a-range ()
  "A range Review takes its patterns from the worktree, not from either end."
  (revu-fixture-in-repo root
    (revu-ignore-test--ignore root "alpha.txt")
    (with-current-buffer (revu-diff-range "main" "feature" "main..feature")
      (should-not (revu-ignore-test--rendered-p "alpha.txt")))))

(ert-deftest revu-ignore-never-hides-a-plain-file ()
  "A plain file was asked for by name, so it renders whatever the list says."
  (revu-fixture-in-repo root
    (revu-ignore-test--ignore root "README.md")
    (revu-file (expand-file-name "README.md" root) "plain")
    (with-current-buffer (revu-buffer-name "plain")
      (should (revu-ignore-test--rendered-p "README.md")))))

;;;; The header and the Export

(defun revu-ignore-test--header (label)
  "Return the header line LABEL opens, without its label, or nil."
  (save-excursion
    (goto-char (point-min))
    (when (re-search-forward (format "^%s: *\\(.*\\)$" label) nil t)
      (match-string-no-properties 1))))

(ert-deftest revu-ignore-header-counts-what-is-hidden ()
  "The header counts the hidden paths, their lines and those with Annotations."
  (revu-fixture-in-repo root
    (revu-ignore-test--ignore root "alpha.txt" "beta.txt")
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-ignore-toggle)
      (should-not (revu-ignore-test--header "Ignored"))
      (revu-fixture-goto-line-matching "^modified   beta\\.txt$")
      (revu-annotate-file "note" "About beta")
      (revu-ignore-toggle)
      (should (equal (revu-ignore-test--header "Ignored")
                     "2 paths hidden (+2 \N{MINUS SIGN}2), 1 with Annotations")))))

(ert-deftest revu-ignore-header-leaves-hidden-paths-out-of-the-size-and-progress ()
  "Hidden Ignored paths are out of Files, Lines and Reviewed; shown, they count.
Ignoring a path says the Review is not about it, so the figures that say
how big the change is and how far along the reviewer is leave it out."
  (revu-fixture-in-repo root
    (revu-ignore-test--ignore root "alpha.txt" "beta.txt")
    (with-current-buffer (revu-diff-worktree nil "worktree")
      ;; The ignore list is itself an untracked file of the worktree.
      (should (equal (revu-ignore-test--header "Files")
                     (concat "3 changed (1 added \N{MIDDLE DOT} 1 deleted "
                             "\N{MIDDLE DOT} 1 renamed)")))
      (should (equal (revu-ignore-test--header "Lines") "+2 \N{MINUS SIGN}2"))
      (should (equal (revu-ignore-test--header "Reviewed") "0/2 hunks"))
      (should (equal (revu-ignore-test--header "Ignored")
                     "2 paths hidden (+2 \N{MINUS SIGN}2)"))
      (revu-ignore-toggle)
      (should (equal (revu-ignore-test--header "Files")
                     (concat "5 changed (2 modified \N{MIDDLE DOT} 1 added "
                             "\N{MIDDLE DOT} 1 deleted \N{MIDDLE DOT} 1 renamed)")))
      (should (equal (revu-ignore-test--header "Lines") "+4 \N{MINUS SIGN}4"))
      (should (equal (revu-ignore-test--header "Reviewed") "0/4 hunks"))
      (should-not (revu-ignore-test--header "Ignored")))))

(ert-deftest revu-ignore-header-leaves-marks-on-hidden-paths-out-of-reviewed ()
  "A mark or a stale hunk on a hidden path counts in neither part of Reviewed."
  (revu-fixture-in-repo root
    (revu-ignore-test--ignore root "alpha.txt")
    (let ((revu-hide-ignored nil))
      (with-current-buffer (revu-diff-worktree nil "worktree")
        (revu-fixture-goto-line-matching "^\\+alpha seven in the worktree$")
        (revu-reviewed-toggle)
        ;; The ignore list is itself an untracked file of the worktree.
        (should (equal (revu-ignore-test--header "Reviewed") "1/4 hunks"))
        (revu-ignore-toggle)
        (should (equal (revu-ignore-test--header "Reviewed") "0/3 hunks"))))
    (revu-fixture-write-file
     root "alpha.txt"
     (replace-regexp-in-string "alpha four" "alpha four edited"
                               (revu-fixture-file-contents root "alpha.txt")
                               t t))
    (with-current-buffer (revu-buffer-name "worktree")
      (revu-reload)
      (should (equal (revu-ignore-test--header "Reviewed") "0/3 hunks"))
      (revu-ignore-toggle)
      (should (equal (revu-ignore-test--header "Reviewed")
                     "0/4 hunks, 1 stale")))))

(ert-deftest revu-ignore-header-leaves-the-line-off-when-nothing-is-hidden ()
  "A Review with no Ignored path draws no line for them."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (should-not (revu-ignore-test--header "Ignored")))))

(ert-deftest revu-ignore-export-keeps-annotations-on-ignored-paths ()
  "The Export renders the Review, so an Ignored path\\='s Annotation is in it."
  (revu-fixture-in-repo root
    (revu-ignore-test--ignore root "beta.txt")
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-ignore-toggle)
      (revu-fixture-goto-line-matching "^modified   beta\\.txt$")
      (revu-annotate-file "note" "About beta")
      (revu-ignore-toggle)
      (should-not (revu-ignore-test--rendered-p "beta.txt"))
      (revu-export))
    (let ((file (expand-file-name ".revu/exports/worktree.md" root)))
      (with-temp-buffer
        (insert-file-contents file)
        (should (string-match-p "^## beta\\.txt (file-level)\nAbout beta"
                                (buffer-string)))))))

(provide 'revu-ignore-test)
;;; revu-ignore-test.el ends here
