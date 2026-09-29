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

(provide 'revu-diff-test)
;;; revu-diff-test.el ends here
