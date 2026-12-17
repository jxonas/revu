;;; revu-diff-test.el --- Tests for how revu runs git  -*- lexical-binding: t; -*-

;;; Commentary:

;; Every git call revu makes runs from a temporary buffer.  These tests
;; assert that git still runs as the calling buffer would run it.

;;; Code:

(require 'ert)
(require 'revu)
(require 'revu-fixture)

;;;; Running git

(ert-deftest revu-diff-runs-the-git-the-calling-buffer-finds ()
  "Git is looked up on the calling buffer\\='s `exec-path'.
envrc gives each buffer its own, and a project can put its own git on it."
  (revu-fixture-in-repo root
    (let* ((bin (make-temp-file "revu-bin-" t))
           (calls (expand-file-name "calls" bin)))
      (unwind-protect
          (progn
            (revu-fixture-write-file
             bin "git" (format "#!/bin/sh\necho called >> %s\nexec %s \"$@\"\n"
                               (shell-quote-argument calls)
                               (shell-quote-argument (executable-find "git"))))
            (set-file-modes (expand-file-name "git" bin) #o755)
            (with-temp-buffer
              (setq-local exec-path (cons bin exec-path))
              (should (equal (revu-diff-head-revision root)
                             (revu-fixture-git-output root "rev-parse" "HEAD"))))
            (should (file-exists-p calls)))
        (delete-directory bin t)))))

;;;; The size of a diff

(ert-deftest revu-diff-size-counts-every-file-and-its-added-and-removed-lines ()
  "A file with no hunks is a changed file with no lines.
A binary file and a mode change have no hunks, and git still counts
them as changed."
  (let ((files (revu-diff-parse
                (concat
                 "diff --git a/a.txt b/a.txt\n"
                 "index 1111111..2222222 100644\n"
                 "--- a/a.txt\n"
                 "+++ b/a.txt\n"
                 "@@ -1,2 +1,3 @@\n"
                 " one\n"
                 "-two\n"
                 "+two changed\n"
                 "+three\n"
                 "diff --git a/logo.png b/logo.png\n"
                 "index 3333333..4444444 100644\n"
                 "Binary files a/logo.png and b/logo.png differ\n"
                 "diff --git a/run.sh b/run.sh\n"
                 "old mode 100644\n"
                 "new mode 100755\n"))))
    (should (= (length files) 3))
    (should (equal (revu-diff-size files)
                   '((("modified" . 3) ("added" . 0) ("deleted" . 0) ("renamed" . 0))
                     2 1)))))

(provide 'revu-diff-test)
;;; revu-diff-test.el ends here
