;;; revu-move-tip-test.el --- Tests for moving a range Review to a new tip  -*- lexical-binding: t; -*-

;;; Commentary:

;; A range Review lasts for the whole exchange with an agent, and the
;; agent moves the tip.  `u' moves the Review to the new tip and keeps its
;; Annotations and Reviewed marks (ADR-0005's amendment).  These tests
;; drive the command in a review buffer over the fixture repository and
;; read what the reviewer and the agent read: the buffer, the Sidecar and
;; the files under .revu.

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'revu)
(require 'revu-fixture)

(defun revu-move-tip-test--line (label)
  "Return the header line LABEL opens, without its label, or nil."
  (save-excursion
    (goto-char (point-min))
    (when (re-search-forward (format "^%s: *\\(.*\\)$" label) nil t)
      (match-string-no-properties 1))))

(defun revu-move-tip-test--commit (root parent path content message)
  "Point feature in ROOT at a commit on PARENT that writes CONTENT to PATH.
The tree is feature\\='s with PATH replaced, built in an index of its own,
so the fixture\\='s worktree, index and checked-out branch stay as they
are.  Return the new commit."
  (let* ((index (make-temp-file "revu-index-"))
         (process-environment (cons (concat "GIT_INDEX_FILE=" index)
                                    process-environment)))
    (unwind-protect
        (let* ((blob (with-temp-buffer
                       (insert content)
                       (let ((default-directory root))
                         (call-process-region (point-min) (point-max) "git"
                                              t t nil "hash-object" "-w"
                                              "--stdin"))
                       (string-trim (buffer-string)))))
          (revu-fixture-git-output root "read-tree" "feature")
          (revu-fixture-git-output root "update-index" "--add" "--cacheinfo"
                                   (format "100644,%s,%s" blob path))
          (let ((commit (revu-fixture-git-output
                         root "commit-tree"
                         (revu-fixture-git-output root "write-tree")
                         "-p" parent "-m" message)))
            (revu-fixture-git-output root "update-ref" "refs/heads/feature"
                                     commit)
            commit))
      (delete-file index))))

(defun revu-move-tip-test--add-beta (root &optional parent)
  "Commit a change to beta.txt on feature in ROOT, on PARENT or feature."
  (revu-move-tip-test--commit root (or parent "feature") "beta.txt"
                              "beta one\nbeta two on feature\nbeta three\n"
                              "Change beta on feature"))

(defun revu-move-tip-test--source (root name)
  "Return the Source of the Sidecar called NAME under ROOT."
  (revu-review-source (revu-fixture-sidecar root name)))

(defun revu-move-tip-test--short (root revision)
  "Return REVISION in ROOT as git abbreviates it."
  (revu-fixture-git-output root "rev-parse" "--short" revision))

(defmacro revu-move-tip-test--answering (tip &rest body)
  "Run BODY with the tip prompt answered by TIP, and fail if it never asks."
  (declare (indent 1))
  (let ((asked (make-symbol "asked")))
    `(let ((,asked nil))
       (cl-letf (((symbol-function 'revu--read-tip)
                  (lambda () (setq ,asked t) ,tip)))
         ,@body)
       (should ,asked))))

(defmacro revu-move-tip-test--never-asking (&rest body)
  "Run BODY, failing if it prompts for a tip."
  `(cl-letf (((symbol-function 'revu--read-tip)
              (lambda () (error "Asked for a tip"))))
     ,@body))

;;;; A followed head

(ert-deftest revu-move-tip-follows-a-moved-name-and-keeps-what-was-done ()
  "After a commit on feature, `u' shows the new diff and keeps the rest.
The Annotation is re-located against the new head, the mark on the hunk
that did not change still holds, the name stays and the notice goes."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-range "main" "feature")
      (revu-fixture-goto-line-matching "^\\+alpha three on feature$")
      (revu-annotate-line "question" "Why on feature?")
      (revu-fixture-goto-line-matching "^\\+alpha three on feature$")
      (revu-reviewed-toggle)
      (should (equal (revu-move-tip-test--line "Reviewed") "1/1 hunk"))
      (let ((commit (revu-move-tip-test--add-beta root)))
        (revu-reload)
        (should (equal (revu-move-tip-test--line "Head")
                       "feature is 1 commit ahead"))
        (should-not (string-match-p "beta two on feature" (revu-fixture-render)))
        (revu-move-tip-test--never-asking
         (call-interactively (key-binding (kbd "u"))))
        (should (equal (buffer-name) (revu-buffer-name "main..feature")))
        (should (string-match-p "^\\+beta two on feature$" (revu-fixture-render)))
        (should (string-match-p "Why on feature\\?" (revu-fixture-render)))
        (should (equal (revu-move-tip-test--line "Reviewed") "1/2 hunks"))
        (should-not (revu-move-tip-test--line "Head"))
        (let ((source (revu-move-tip-test--source root "main..feature")))
          (should (equal (revu-source-head source) commit))
          (should (equal (alist-get 'typed source)
                         '((base . "main") (head . "feature")))))
        (let ((placement (car (revu-annotate-placements (revu-review) root))))
          (should (eq (revu-render-placement-state placement) 'fresh)))))))

(ert-deftest revu-move-tip-follows-a-rewritten-tip ()
  "An amend of the tip is moved to like a commit on top of it."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-range "main" "feature")
      (revu-fixture-goto-line-matching "^\\+alpha three on feature$")
      (revu-annotate-line "note" "Still here after the amend")
      (let ((commit (revu-move-tip-test--add-beta root "feature~1")))
        (revu-reload)
        (should (equal (revu-move-tip-test--line "Head")
                       "feature was rewritten"))
        (revu-move-tip-test--never-asking (revu-move-tip))
        (should (equal (revu-source-head
                        (revu-move-tip-test--source root "main..feature"))
                       commit))
        (should (string-match-p "^\\+beta two on feature$" (revu-fixture-render)))
        (should (string-match-p "Still here after the amend"
                                (revu-fixture-render)))
        (should-not (revu-move-tip-test--line "Head"))))))

(ert-deftest revu-move-tip-asks-on-a-followed-head-with-a-prefix-argument ()
  "A prefix argument asks for the tip, so work that changed branch is followed."
  (revu-fixture-in-repo root
    (revu-fixture-git-output root "branch" "other" "feature")
    (with-current-buffer (revu-diff-range "main" "feature")
      (let ((commit (revu-move-tip-test--add-beta root)))
        (revu-fixture-git-output root "branch" "-f" "elsewhere" commit)
        (revu-fixture-git-output root "update-ref" "refs/heads/feature"
                                 (revu-fixture-git-output root "rev-parse"
                                                          "other"))
        (revu-move-tip-test--answering "elsewhere"
          (let ((current-prefix-arg '(4)))
            (call-interactively #'revu-move-tip)))
        (should (equal (buffer-name) (revu-buffer-name "main..elsewhere")))
        (let ((source (revu-move-tip-test--source root "main..elsewhere")))
          (should (equal (revu-source-head source) commit))
          (should (equal (alist-get 'typed source)
                         '((base . "main") (head . "elsewhere")))))
        (should-not (revu-fixture-sidecar root "main..feature"))))))

(ert-deftest revu-move-tip-follows-a-tip-whose-recorded-head-is-gone ()
  "A recorded head the repository no longer holds reads as moved, not missing."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-range "main" "feature")
      (let ((commit (revu-move-tip-test--add-beta root "feature~1")))
        (revu-fixture-git-output root "reflog" "expire" "--expire=now" "--all")
        (revu-fixture-git-output root "gc" "-q" "--prune=now")
        (revu-move-tip-test--never-asking (revu-move-tip))
        (should (equal (revu-source-head
                        (revu-move-tip-test--source root "main..feature"))
                       commit))
        (should (string-match-p "^\\+beta two on feature$"
                                (revu-fixture-render)))))))

;;;; A fixed head

(ert-deftest revu-move-tip-asks-for-a-fixed-head-and-renames-the-review ()
  "`a..b' becomes `a..c', with its Sidecar, Export and buffer."
  (revu-fixture-in-repo root
    (let* ((base (revu-move-tip-test--short root "feature~1"))
           (old (format "%s..%s" base (revu-move-tip-test--short root "feature"))))
      (with-current-buffer (revu-diff-commit "feature")
        (should (equal (buffer-name) (revu-buffer-name old)))
        (revu-fixture-goto-line-matching "^\\+alpha three on feature$")
        (revu-annotate-line "note" "Carried over")
        (revu-export)
        (let* ((commit (revu-move-tip-test--add-beta root))
               (short (revu-move-tip-test--short root commit))
               (new (format "%s..%s" base short)))
          (revu-move-tip-test--answering short (revu-move-tip))
          (should (equal (buffer-name) (revu-buffer-name new)))
          (should-not (get-buffer (revu-buffer-name old)))
          (should-not (revu-fixture-sidecar root old))
          (should-not (file-exists-p
                       (expand-file-name (format ".revu/exports/%s.md" old) root)))
          (should (file-exists-p
                   (expand-file-name (format ".revu/exports/%s.md" new) root)))
          (let ((review (revu-fixture-sidecar root new)))
            (should (equal (revu-review-name review) new))
            (should (equal (revu-source-head (revu-review-source review)) commit))
            (should (equal (alist-get 'head (alist-get 'typed (revu-review-source
                                                                 review)))
                           short))
            (should (equal (length (revu-review-annotations review)) 1)))
          (should (string-match-p "^\\+beta two on feature$" (revu-fixture-render)))
          (should (equal (revu-move-tip-test--line "Review") new)))))))

(ert-deftest revu-move-tip-records-the-offered-head-as-a-commit ()
  "Accepting HEAD at the prompt records the commit it names, abbreviated."
  (revu-fixture-in-repo root
    (let ((base (revu-move-tip-test--short root "feature~1")))
      (with-current-buffer (revu-diff-commit "feature")
        (let* ((commit (revu-move-tip-test--add-beta root))
               (short (revu-move-tip-test--short root commit)))
          ;; HEAD now names feature's new tip, with the worktree untouched.
          (revu-fixture-git-output root "symbolic-ref" "HEAD" "refs/heads/feature")
          (revu-move-tip-test--answering "HEAD" (revu-move-tip))
          (should (equal (buffer-name)
                         (revu-buffer-name (format "%s..%s" base short))))
          (should (equal (alist-get 'head (alist-get 'typed
                                                     (revu-review-source
                                                      (revu-review))))
                         short)))))))

(ert-deftest revu-move-tip-keeps-a-name-the-reviewer-chose ()
  "A Review the reviewer named keeps its name when its tip moves."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-commit "feature" "mine")
      (let ((commit (revu-move-tip-test--add-beta root)))
        (revu-move-tip-test--answering "feature" (revu-move-tip))
        (should (equal (buffer-name) (revu-buffer-name "mine")))
        (should (equal (revu-source-head (revu-move-tip-test--source root "mine"))
                       commit))))))

(ert-deftest revu-move-tip-asks-on-a-review-with-no-typed-record ()
  "A Review saved before the typed record asks, keeps its name, gains no record."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-range "main" "feature")
      (revu-fixture-goto-line-matching "^\\+alpha three on feature$")
      (revu-annotate-line "note" "Older than the typed record"))
    (let ((review (revu-fixture-sidecar root "main..feature")))
      (setf (alist-get 'source review)
            (revu-source-identity (revu-review-source review)))
      (let ((coding-system-for-write 'utf-8-unix))
        (write-region (revu-review-encode review) nil
                      (expand-file-name ".revu/reviews/main..feature.json" root)
                      nil 'silent)))
    (revu-fixture-kill-review-buffers)
    (revu-open "main..feature")
    (with-current-buffer (revu-buffer-name "main..feature")
      (let ((commit (revu-move-tip-test--add-beta root)))
        (revu-move-tip-test--answering "feature" (revu-move-tip))
        (should (equal (buffer-name) (revu-buffer-name "main..feature")))
        (let ((source (revu-move-tip-test--source root "main..feature")))
          (should (equal (revu-source-head source) commit))
          (should-not (alist-get 'typed source)))
        (should (string-match-p "Older than the typed record"
                                (revu-fixture-render)))))))

;;;; What u refuses

(defmacro revu-move-tip-test--refuses (root name &rest body)
  "Run BODY, which must signal, and check the Review NAME under ROOT is as it was.
The Sidecar\\='s text, the buffer\\='s name and the buffer\\='s text are compared
before and after."
  (declare (indent 2))
  (let ((text (make-symbol "text"))
        (render (make-symbol "render")))
    `(let ((,text (revu-fixture-sidecar-text ,root ,name))
           (,render (revu-fixture-render)))
       ,@body
       (should (equal (revu-fixture-sidecar-text ,root ,name) ,text))
       (should (equal (buffer-name) (revu-buffer-name ,name)))
       (should (equal (revu-fixture-render) ,render)))))

(ert-deftest revu-move-tip-says-so-when-the-tip-has-not-moved ()
  "A followed head still on the recorded commit changes nothing."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-range "main" "feature")
      (revu-move-tip-test--refuses root "main..feature"
        (should-error (revu-move-tip) :type 'user-error))
      (let ((head (revu-move-tip-test--short root "feature")))
        (revu-move-tip-test--refuses root "main..feature"
          (revu-move-tip-test--answering head
            (should-error (revu-move-tip t) :type 'user-error)))))))

(ert-deftest revu-move-tip-refuses-a-source-that-is-not-a-range ()
  "A worktree Review has no tip to move."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-worktree nil "worktree")
      (revu-move-tip-test--refuses root "worktree"
        (should-error (revu-move-tip) :type 'user-error)))))

(ert-deftest revu-move-tip-refuses-a-tip-that-differs-from-the-base-by-nothing ()
  "Moving to a tip with no diff against the base leaves the Review alone."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-range "main" "feature")
      (revu-move-tip-test--refuses root "main..feature"
        (revu-move-tip-test--answering "main"
          (should-error (revu-move-tip t) :type 'user-error))))))

(ert-deftest revu-move-tip-refuses-a-name-another-review-has ()
  "A new name another Review already has is refused, naming it."
  (revu-fixture-in-repo root
    (let* ((base (revu-move-tip-test--short root "feature~1"))
           (old (format "%s..%s" base (revu-move-tip-test--short root "feature"))))
      (revu-diff-commit "feature")
      (let* ((commit (revu-move-tip-test--add-beta root))
             (short (revu-move-tip-test--short root commit))
             (taken (format "%s..%s" base short)))
        (revu-diff-range base short)
        (let ((other (revu-fixture-sidecar-text root taken)))
          (with-current-buffer (revu-buffer-name old)
            (revu-move-tip-test--refuses root old
              (revu-move-tip-test--answering short
                (let ((error (should-error (revu-move-tip) :type 'user-error)))
                  (should (string-match-p (regexp-quote taken)
                                          (cadr error)))))))
          (should (equal (revu-fixture-sidecar-text root taken) other)))))))

(ert-deftest revu-move-tip-refuses-a-name-another-buffer-has ()
  "A buffer already under the new name is found before any file moves."
  (revu-fixture-in-repo root
    (let ((base (revu-move-tip-test--short root "feature~1"))
          (old (format "%s..%s" (revu-move-tip-test--short root "feature~1")
                       (revu-move-tip-test--short root "feature"))))
      (with-current-buffer (revu-diff-commit "feature")
        (let* ((short (revu-move-tip-test--short
                       root (revu-move-tip-test--add-beta root)))
               (in-the-way (get-buffer-create
                            (revu-buffer-name (format "%s..%s" base short)))))
          (unwind-protect
              (revu-move-tip-test--refuses root old
                (revu-move-tip-test--answering short
                  (should-error (revu-move-tip) :type 'user-error)))
            (kill-buffer in-the-way)))))))

(defun revu-move-tip-test--touch-sidecar (root name)
  "Write over the Sidecar called NAME under ROOT, as an agent would."
  (let ((file (expand-file-name (format ".revu/reviews/%s.json" name) root)))
    (with-temp-file file
      (insert (string-replace "\"schema\":1" "\"schema\":1,\"agent\":true"
                              (revu-fixture-sidecar-text root name))))))

(ert-deftest revu-move-tip-refuses-under-the-write-guard ()
  "With the Sidecar changed on disk, nothing moves and the file is as written.
A Review that keeps its name and one that would be renamed are both held."
  (revu-fixture-in-repo root
    (with-current-buffer (revu-diff-range "main" "feature")
      (revu-move-tip-test--add-beta root)
      (revu-move-tip-test--touch-sidecar root "main..feature")
      (revu-move-tip-test--refuses root "main..feature"
        (should-error (revu-move-tip) :type 'revu-sidecar-changed))))
  (revu-fixture-in-repo root
    (let* ((base (revu-move-tip-test--short root "feature~1"))
           (old (format "%s..%s" base (revu-move-tip-test--short root "feature"))))
      (with-current-buffer (revu-diff-commit "feature")
        (revu-fixture-goto-line-matching "^\\+alpha three on feature$")
        (revu-annotate-line "note" "Mine")
        (revu-export)
        (should (file-exists-p
                 (expand-file-name (format ".revu/exports/%s.md" old) root)))
        (let* ((commit (revu-move-tip-test--add-beta root))
               (short (revu-move-tip-test--short root commit))
               (new (format "%s..%s" base short)))
          (revu-move-tip-test--touch-sidecar root old)
          (revu-move-tip-test--refuses root old
            (revu-move-tip-test--answering short
              (should-error (revu-move-tip) :type 'revu-sidecar-changed)))
          (should-not (revu-fixture-sidecar root new))
          (should (file-exists-p
                   (expand-file-name (format ".revu/exports/%s.md" old) root))))))))

(provide 'revu-move-tip-test)
;;; revu-move-tip-test.el ends here
