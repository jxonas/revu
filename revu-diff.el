;;; revu-diff.el --- Generate and parse the unified diffs revu reviews  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Jonas Rodrigues

;; Author: Jonas Rodrigues

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; The Source side of revu: the git invocations that produce a unified
;; diff, and the parser that turns one into the files, hunks and lines
;; the review buffer renders.
;;
;; revu parses diffs itself rather than borrowing another package's
;; washer (ADR-0008), so the shape the renderer sees is revu's own: a
;; file carries its path and the hunks under it, a hunk carries its `@@'
;; header and its lines, and a line carries its Origin, its number and
;; the text as the diff wrote it.  Origin decides which file the number
;; counts in: a removal is numbered in the old file, everything else in
;; the new.
;;
;; Every git command runs with the configuration that could change the
;; shape of a diff turned off, so what revu parses does not depend on the
;; reviewer's git configuration.

;;; Code:

(require 'cl-lib)
(require 'seq)
(require 'subr-x)
(require 'revu-record)

(define-error 'revu-git-failed
  "A git command revu ran failed"
  'error)

(cl-defstruct (revu-diff-file (:constructor revu-diff-file-create)
                              (:copier nil))
  "One file of a parsed diff.
PATH is the file as the diff leaves it and OLD-PATH as it found it; they
differ only for a rename.  STATUS is `modified', `added', `deleted' or
`renamed', and HUNKS are the file's hunks, in diff order -- a rename with
no edits and a mode change both have none.

PLAIN says the file is a plain file under review rather than one the
diff parser built, and CONTENT is what it holds, verbatim -- nil for a
plain file that has since been deleted, which is why PLAIN and not
CONTENT is what tells the two apart.  A plain file's Reviewed mark is
taken over exactly these bytes (ADR-0009), which is why they are kept
rather than re-joined from the lines."
  path old-path status hunks plain content)

(cl-defstruct (revu-diff-hunk (:constructor revu-diff-hunk-create)
                              (:copier nil))
  "One hunk of a parsed diff.
HEADER is the `@@' line verbatim, OLD-START and NEW-START the first line
the hunk covers on each side, and LINES a list of (ORIGIN NUMBER TEXT):
the line's Origin, its number in the file that Origin counts in, and the
diff's text for it, leading origin character included."
  header old-start new-start lines)

;;;; The size of a diff

(defconst revu-diff-statuses '("modified" "added" "deleted" "renamed")
  "The statuses a parsed file can have, in the order a breakdown lists them.")

(defun revu-diff-size (files)
  "Return how big a diff made of FILES is.
It is (STATUSES ADDED REMOVED): STATUSES is how many of FILES have each
status, as an alist in `revu-diff-statuses' order, and ADDED and REMOVED
count the added and removed lines across every hunk.  The count is read off
the parse rather than asked of git, so a patch has one too.  A file with
no hunks -- a binary file, a rename with no edits, a mode change -- is
a changed file with no lines, as git counts it."
  (let ((added 0)
        (removed 0))
    (dolist (file files)
      (dolist (hunk (revu-diff-file-hunks file))
        (dolist (line (revu-diff-hunk-lines hunk))
          (pcase (car line)
            ("added" (setq added (1+ added)))
            ("removed" (setq removed (1+ removed)))))))
    (list (mapcar (lambda (status)
                    (cons status
                          (seq-count (lambda (file)
                                       (equal (revu-diff-file-status file) status))
                                     files)))
                  revu-diff-statuses)
          added removed)))

;;;; Running git

(defconst revu-diff--git-configuration
  '("-c" "diff.noprefix=false"
    "-c" "diff.mnemonicPrefix=false"
    "-c" "diff.external="
    "-c" "core.quotepath=false")
  "Git configuration that pins the shape of the diffs revu parses.
A reviewer who has turned path prefixes off, or an external diff on,
still gets the unified diff this parser reads.")

(defconst revu-diff--diff-options
  '("--no-color" "--no-ext-diff" "--unified=3")
  "Options every `git diff' revu runs carries.")

(defun revu-diff--call (root arguments &optional input)
  "Run git with ARGUMENTS in ROOT, with INPUT as its standard input.
Return a cons of the exit status and the output.  Git is the one the
caller\\='s variable `exec-path' finds, run in the caller\\='s
`process-environment'."
  ;; envrc gives each buffer its own of both, and the temporary buffer
  ;; would see the global ones: a throwaway `GIT_INDEX_FILE' bound by the
  ;; caller would not reach git, and the index written would be the
  ;; repository's own.
  (let ((caller-environment process-environment)
        (caller-path exec-path))
    (with-temp-buffer
      (let* ((process-environment caller-environment)
             (exec-path caller-path)
             (default-directory (file-name-as-directory root))
             (arguments (append '("--no-pager") revu-diff--git-configuration
                                arguments))
             (status (if input
                         (progn
                           (insert input)
                           (apply #'call-process-region (point-min) (point-max)
                                  "git" t t nil arguments))
                       (apply #'call-process "git" nil t nil arguments))))
        (cons status (buffer-string))))))

(defun revu-diff--git (root &rest arguments)
  "Run git with ARGUMENTS in ROOT and return its output.
Signal `revu-git-failed' when git does, quoting what it said: a review
opened over a diff git refused to produce would be a review of nothing."
  (let ((result (revu-diff--call root arguments)))
    (unless (eq (car result) 0)
      (signal 'revu-git-failed
              (list (format "git %s failed in %s: %s"
                            (string-join arguments " ") root
                            (string-trim (cdr result))))))
    (cdr result)))

(defun revu-diff-head-revision (root)
  "Return the Revision HEAD names in the repository at ROOT."
  (string-trim (revu-diff--git root "rev-parse" "HEAD")))

(defun revu-diff-resolve-revision (root revision)
  "Return the object REVISION names in ROOT, or nil when it names none."
  (let ((result (revu-diff--call
                 root (list "rev-parse" "--verify" "--quiet"
                            (concat revision "^{}")))))
    (when (eq (car result) 0)
      (string-trim (cdr result)))))

(defun revu-diff-merge-base (root a b)
  "Return the commit where Revisions A and B last diverged in ROOT.
Return nil when they share no history, or when either names nothing.
This is what a three-dot range means, and a Source records the commit it
resolves to rather than the notation it was written with."
  (let ((result (revu-diff--call root (list "merge-base" a b))))
    (when (eq (car result) 0)
      (string-trim (cdr result)))))

(defun revu-diff-commits-ahead (root from to)
  "Return how many commits TO is ahead of FROM in ROOT, or `rewritten'.
`rewritten' when FROM is not an ancestor of TO, which is what an amend
or a rebase leaves behind; a FROM this repository no longer holds is no
ancestor either."
  (if (eq (car (revu-diff--call root (list "merge-base" "--is-ancestor"
                                           from to)))
          0)
      (string-to-number
       (revu-diff--git root "rev-list" "--count" (format "%s..%s" from to)))
    'rewritten))

(defun revu-diff-abbreviate-revision (root revision)
  "Return REVISION abbreviated as far as ROOT still resolves it.
This is git's own abbreviation, which is the length a log shows an
object id at.  Return nil when git will not abbreviate it."
  (let ((result (revu-diff--call root (list "rev-parse" "--short" revision))))
    (when (eq (car result) 0)
      (string-trim (cdr result)))))

(defun revu-diff-describe-revision (root revision)
  "Return REVISION as its abbreviated id and subject, or nil when ROOT has none.
This is how a Revision is named to the reviewer -- \"abc1234 Add the
header section\" -- rather than as the forty characters the record holds.
Nil when git does not know the object as a commit -- a Revision rebased
away is gone.  The caller falls back to the id it has.

The abbreviation is git\\='s own, so it is the length a log shows the object
at, and one call answers for both halves."
  (let ((result (revu-diff--call
                 root (list "log" "-1" "--no-decorate" "--format=%h %s"
                            (concat revision "^{commit}")))))
    (when (eq (car result) 0)
      (let ((described (string-trim (cdr result))))
        (unless (string-empty-p described)
          described)))))

(defun revu-diff-revision-names (root)
  "Return the local branch and tag names the repository at ROOT carries.
These are the Revisions a reviewer picks one of by name, and the whole
of what revu offers for completion.  Remote branches are left out: they
can still be written, and offering every ref a fetch dragged in buries
the handful that are being worked on."
  (split-string (revu-diff--git root "for-each-ref" "--format=%(refname:short)"
                                "refs/heads" "refs/tags")
                "\n" t))

(defun revu-diff--pathspecs (paths)
  "Return the `git diff' arguments limiting a diff to PATHS, or nil.
The pathspecs come last, behind the `--' that keeps git from reading one
of them as a Revision."
  (when (> (length paths) 0)
    (cons "--" (append paths nil))))

(defconst revu-diff--untracked-exclude "--exclude=/.revu/"
  "The `git ls-files' argument keeping a Review from listing its own state.
The Review\\='s own Sidecar, Export and kept diff are written under
`revu-directory-name' -- spelled out here because that lives a layer
above this file -- and a Review that listed the file it is being written
into would carry a file whose content changed with every Annotation.
The exclusion is anchored to the root, so a directory of that name
someone keeps deeper in the tree is theirs.")

(defun revu-diff--untracked-paths (root paths)
  "Return the untracked files of the worktree at ROOT, in git\\='s order.
Ignored files are not among them: `--exclude-standard' is what makes
`.gitignore' mean here what it means everywhere else.  PATHS, when
given, is the Narrowing, and limits these exactly as it limits the
tracked half of the Source.

An entry ending in a slash is a repository nested in this one, which git
reports whole rather than descending into.  It is dropped: there is no
diff of a directory to take, and asking for one would fail the Source
the reviewer asked for over a repository that is not theirs."
  (seq-remove
   (lambda (path) (string-suffix-p "/" path))
   (split-string (apply #'revu-diff--git root "ls-files" "--others"
                        "--exclude-standard" revu-diff--untracked-exclude "-z"
                        (revu-diff--pathspecs paths))
                 "\0" t)))

(defun revu-diff--untracked-text (root path)
  "Return the all-added diff of the untracked file PATH under ROOT.
`git diff --no-index' against the null device writes the file as the
added file it is, with the same options the rest of the Source is cut
with -- so its hunk carries the content lines it will carry once the
file is staged, and a Reviewed mark taken over it holds across the `git
add' unless a clean filter rewrites the bytes on the way into the
index.  Git reports a difference by exiting 1, which is the whole point
of the call; anything above that is a failure like any other."
  (let ((result (revu-diff--call
                 root (append (list "diff" "--no-index")
                              revu-diff--diff-options
                              (list "--" null-device path)))))
    (unless (memq (car result) '(0 1))
      (signal 'revu-git-failed
              (list (format "git diff of the untracked %s failed in %s: %s"
                            path root (string-trim (cdr result))))))
    (cdr result)))

(defun revu-diff-worktree-text (root revision &optional paths)
  "Return the unified diff of the worktree at ROOT against REVISION.
Everything uncommitted is here, staged or not: the reviewer asking for
the worktree is asking to read what they are about to commit, and a
change that has already been staged is still one of them.  Diffing
against the Revision the Review records is also what lets a removed line
re-locate in the base blob (ADR-0003).  PATHS, when given, is the
Narrowing the diff is limited to.

An untracked file is here too, as an all-added file appended after the
diff git gives (ADR-0005\\='s untracked-files amendment).  `git diff' shows
no file git does not track, and forgetting to stage a new file is the
common case, so a Source promising everything the worktree carries has
to go and ask for those separately.  A path the diff already names is
left to the diff: a file deleted from the index and written again is
both, and rendering it twice would leave its Reviewed marks and its
folds unable to say which of the two they meant."
  (let* ((diffed (apply #'revu-diff--git root "diff" revision
                        (append revu-diff--diff-options
                                (revu-diff--pathspecs paths))))
         (spoken-for (revu-diff--diffed-paths diffed)))
    (apply #'concat diffed
           (mapcar (lambda (path) (revu-diff--untracked-text root path))
                   (seq-remove (lambda (path) (member path spoken-for))
                               (revu-diff--untracked-paths root paths))))))

(defun revu-diff-staged-text (root &optional paths)
  "Return the unified diff of the index at ROOT against HEAD.
PATHS, when given, is the Narrowing the diff is limited to."
  (apply #'revu-diff--git root "diff" "--cached"
         (append revu-diff--diff-options (revu-diff--pathspecs paths))))

(defun revu-diff-range-text (root base head &optional paths)
  "Return the unified diff between Revisions BASE and HEAD in ROOT.
PATHS, when given, is the Narrowing the diff is limited to."
  (apply #'revu-diff--git root "diff"
         (append revu-diff--diff-options
                 (list (format "%s..%s" base head))
                 (revu-diff--pathspecs paths))))

(defun revu-diff-show-file (root revision path)
  "Return the content of PATH at REVISION in ROOT, or nil when it has none.
This is where a line the diff removed still lives: it is gone from the
worktree, so an Anchor on it re-locates inside the base blob (ADR-0003).
PATH is the Target's recorded path, which a later rename never rewrites."
  (let ((result (revu-diff--call root (list "show" (format "%s:%s" revision
                                                           path)))))
    (when (eq (car result) 0)
      (cdr result))))

;;;; Ignored paths

(defconst revu-diff-ignore-file ".review/ignore"
  "The repository\\='s list of paths not worth reading, relative to its root.
It is legu\\='s ignore list, in gitignore syntax.")

(defun revu-diff-ignored-paths (root paths)
  "Return those of PATHS that the ignore list of the worktree at ROOT matches.
The list is `revu-diff-ignore-file' as the worktree holds it, whatever
Revisions the Source is between.  Nil when there is no list, or ROOT is
in no repository.

git does the matching, as legu does with `git ls-files -i
--exclude-from', so a pattern means here exactly what it means there.
`ls-files' only matches what an index holds, and PATHS may name a file
git does not track or one the worktree no longer has, so every one of
them is put in a throwaway index of its own first.  The index points
each path at the empty blob without writing it: `--info-only' records
names, and names are all the matching reads."
  (let ((list (expand-file-name revu-diff-ignore-file root))
        (index (make-temp-name
                (expand-file-name "revu-ignore-index-" temporary-file-directory))))
    (when (and paths (file-regular-p list))
      (unwind-protect
          (let* ((process-environment (cons (concat "GIT_INDEX_FILE=" index)
                                            process-environment))
                 ;; Each call answers nil when git fails, and a failure
                 ;; anywhere -- no repository, say -- hides nothing.
                 (output (lambda (arguments &optional input)
                           (let ((result (revu-diff--call root arguments input)))
                             (when (eq (car result) 0)
                               (cdr result)))))
                 (empty (funcall output (list "hash-object" "-t" "blob"
                                              null-device))))
            (when (and empty
                       (funcall output
                                (list "update-index" "--add" "--info-only"
                                      "-z" "--index-info")
                                (mapconcat (lambda (path)
                                             (format "100644 %s\t%s\0"
                                                     (string-trim empty) path))
                                           paths "")))
              (split-string (or (funcall output
                                         (list "ls-files" "-z" "-i" "-c"
                                               (concat "--exclude-from=" list)))
                                "")
                            "\0" t)))
        (dolist (file (list index (concat index ".lock")))
          (when (file-exists-p file)
            (delete-file file)))))))

;;;; Path resolution

(defun revu-diff--name-status-arguments (source)
  "Return the `git diff' arguments naming what SOURCE was taken over.
ADR-0004 writes this as `<base>..worktree' for the worktree Source: the
question is what became of the path by now.  A range asks
`<base>..<head>' instead, because its head is what the reviewer read and
the disk may hold another branch, and a staged Source asks `<base>..index',
because the index is what the reviewer read and the disk may hold
unstaged changes (ADR-0004\\='s range and staged amendments)."
  (let ((base (revu-source-base source)))
    (pcase (revu-source-kind source)
      ("worktree" (and base (list base)))
      ("staged" (and base (list "--cached" base)))
      ("range" (let ((head (revu-source-head source)))
                 (and base head (list base head)))))))

(defun revu-diff--renames (root arguments)
  "Return what became of the paths in ROOT that ARGUMENTS compare, as an alist.
ARGUMENTS are what `git diff -M --name-status' is given after its
options; nil asks nothing.  One call answers for every path at once, so
a load costs one git invocation however many Annotations went missing."
  (let ((renames nil))
    (when arguments
      (dolist (line (split-string
                     (apply #'revu-diff--git root "diff" "-M" "--name-status"
                            arguments)
                     "\n" t))
        (let ((fields (split-string line "\t")))
          (pcase (substring (car fields) 0 1)
            ("R" (push (cons (nth 1 fields) (cons 'renamed (nth 2 fields)))
                       renames))
            ("D" (push (cons (nth 1 fields) 'deleted) renames))))))
    renames))

(defun revu-diff--missing-on-disk (root paths)
  "Return those of PATHS that are not on disk under ROOT."
  (seq-remove (lambda (path) (file-exists-p (expand-file-name path root)))
              paths))

(defun revu-diff--missing-from-listing (root paths listing)
  "Return those of PATHS that the git command LISTING does not name in ROOT.
LISTING is a `git' argument list that ends in `--' and prints NUL-separated
names when PATHS are appended to it; nil names nothing."
  (let* ((result (and listing paths
                      (revu-diff--call root (append listing paths))))
         (held (and (eq (car result) 0)
                    (split-string (cdr result) "\0" t))))
    (seq-remove (lambda (path) (member path held)) paths)))

(defun revu-diff--missing-paths (root source paths)
  "Return those of PATHS that SOURCE does not hold today under ROOT.
A range holds what its recorded head holds, whatever is checked out, and
a staged Source what the index holds, whatever the worktree holds since;
the worktree and plain-file Sources hold what is on disk (ADR-0004\\='s
range and staged amendments)."
  (pcase (revu-source-kind source)
    ("range"
     (let ((head (revu-source-head source)))
       (revu-diff--missing-from-listing
        root paths
        (and head (list "ls-tree" "-r" "-z" "--name-only" head "--")))))
    ("staged"
     (revu-diff--missing-from-listing
      root paths (list "ls-files" "-z" "--cached" "--")))
    (_ (revu-diff--missing-on-disk root paths))))

(defun revu-diff--resolution (paths missing renames)
  "Return PATHS as an alist of resolutions, given MISSING and RENAMES.
A path not in MISSING is present, one RENAMES names takes its answer,
and any other is deleted.  RENAMES is a function of no arguments that
returns an alist as `revu-diff--renames' does.  It is called only when
some path is missing, since it costs a git call."
  (let ((renamed (and missing (funcall renames))))
    (mapcar (lambda (path)
              (cons path
                    (cond
                     ((not (member path missing)) 'present)
                     ((alist-get path renamed nil nil #'equal))
                     (t 'deleted))))
            paths)))

(defun revu-diff-resolve-paths (root source paths)
  "Return where each of PATHS is now under ROOT, given SOURCE, as an alist.
A resolution is `present', `deleted', or a cons of `renamed' and the
path the file has now.  It is derived on every load and never persisted,
because the answer changes the moment somebody runs git.

A plain-file Review never follows a rename: a missing file is deleted,
whether or not it happens to sit inside a repository (ADR-0004).

A patch is asked nothing at all: it is immutable and was not necessarily
taken here, so its every path is present.  A diff from another machine
names files this repository has never held, and reading those as deleted
would orphan the Annotations on a Source that cannot change.

A range is resolved between its base and its head, and a staged Source
between its base and the index, not against the disk, so a file the
head or the index holds keeps its Annotations whatever the disk holds
\(ADR-0004\\='s range and staged amendments)."
  (if (equal (revu-source-kind source) "patch")
      (mapcar (lambda (path) (cons path 'present)) paths)
    (revu-diff--resolution
     paths (revu-diff--missing-paths root source paths)
     (lambda ()
       (unless (equal (revu-source-kind source) "file")
         (revu-diff--renames root (revu-diff--name-status-arguments
                                   source)))))))

(defun revu-diff-resolve-on-disk (root paths)
  "Return where each of PATHS in the index is on disk under ROOT, as an alist.
A resolution is as `revu-diff-resolve-paths' gives it.  A path the disk
lacks is followed to the name `git diff -M --name-status' gives it
between the index and the worktree.  git sees a rename there only when
the new name is in the index too, as after `git add -N'; a file moved
with a plain `mv' reads as deleted (ADR-0003\\='s staged amendment)."
  (revu-diff--resolution
   paths (revu-diff--missing-on-disk root paths)
   (lambda () (revu-diff--renames root (list "--")))))

;;;; Parsing

(defconst revu-diff--file-header-regexp
  "\\`diff --git a/\\(.*\\) b/\\(.*\\)\\'"
  "Regexp matching the `diff --git' line that opens a file's diff.")

(defun revu-diff--diffed-paths (text)
  "Return the paths the unified diff TEXT already names.
Read off the `diff --git' headers rather than by parsing: the caller
only needs to know which paths are spoken for, and a hunk line can never
be mistaken for a header because every one of them opens with `+', `-',
a space or a backslash."
  (let ((paths nil))
    (dolist (line (split-string text "\n") (nreverse paths))
      (when (string-match revu-diff--file-header-regexp line)
        (push (match-string 2 line) paths)))))

(defconst revu-diff--hunk-header-regexp
  "\\`@@ -\\([0-9]+\\)\\(?:,[0-9]+\\)? \\+\\([0-9]+\\)\\(?:,[0-9]+\\)? @@"
  "Regexp matching the `@@' line that opens a hunk.")

(defun revu-diff-parse (text)
  "Return the files the unified diff TEXT describes.
Each is a `revu-diff-file'.  A file with no hunks -- a pure rename, a
deletion recorded by header alone -- is kept: the reviewer must still see
that it changed."
  (let ((files nil) (path nil) (old-path nil) (status nil)
        (hunks nil) (hunk nil) (lines nil) (old 0) (new 0))
    (cl-labels
        ((close-hunk ()
           (when hunk
             (setf (revu-diff-hunk-lines hunk) (nreverse lines))
             (push hunk hunks))
           (setq hunk nil lines nil))
         (close-file ()
           (close-hunk)
           (when path
             (push (revu-diff-file-create :path path
                                          :old-path (or old-path path)
                                          :status (or status "modified")
                                          :hunks (nreverse hunks))
                   files))
           (setq path nil old-path nil status nil hunks nil)))
      ;; The newline that ends the diff closes its last line; it does not
      ;; open another one.
      (dolist (line (split-string (replace-regexp-in-string "\n\\'" "" text)
                                  "\n"))
        (cond
         ((string-match revu-diff--file-header-regexp line)
          (close-file)
          (setq old-path (match-string 1 line)
                path (match-string 2 line)))
         ((null path) nil)
         ((string-prefix-p "new file mode" line) (setq status "added"))
         ((string-prefix-p "deleted file mode" line) (setq status "deleted"))
         ((string-prefix-p "rename from " line)
          (setq status "renamed"
                old-path (substring line (length "rename from "))))
         ((string-prefix-p "rename to " line)
          (setq status "renamed"
                path (substring line (length "rename to "))))
         ((string-match revu-diff--hunk-header-regexp line)
          (close-hunk)
          (setq old (string-to-number (match-string 1 line))
                new (string-to-number (match-string 2 line))
                hunk (revu-diff-hunk-create :header line
                                            :old-start old
                                            :new-start new
                                            :lines nil)))
         ((null hunk) nil)
         ((string-prefix-p "\\" line) nil)   ; "\ No newline at end of file".
         ((string-prefix-p "+" line)
          (push (list "added" new line) lines)
          (setq new (1+ new)))
         ((string-prefix-p "-" line)
          (push (list "removed" old line) lines)
          (setq old (1+ old)))
         ((or (string-prefix-p " " line) (string-empty-p line))
          ;; git writes a context line as a space and the text; an empty
          ;; context line reaches us as the empty string.
          (push (list "context" new (if (string-empty-p line) " " line)) lines)
          (setq old (1+ old) new (1+ new)))))
      (close-file))
    (nreverse files)))

(defun revu-diff-text (files)
  "Return FILES, a parsed diff, as unified diff text.
Parsing the text with `revu-diff-parse' gives FILES back.  The text
holds each file\\='s header, its rename or its status, and its hunks with
their lines as the diff wrote them.  What the parse does not keep is
lost: the `index' line, each file\\='s own mode (an added or deleted
file is written with mode 100644), and the note that a file ends with
no newline."
  (mapconcat
   (lambda (file)
     (let ((path (revu-diff-file-path file))
           (old-path (revu-diff-file-old-path file)))
       (concat
        (format "diff --git a/%s b/%s\n" old-path path)
        (pcase (revu-diff-file-status file)
          ("added" "new file mode 100644\n")
          ("deleted" "deleted file mode 100644\n")
          ("renamed" (format "rename from %s\nrename to %s\n" old-path path)))
        (mapconcat
         (lambda (hunk)
           (concat (revu-diff-hunk-header hunk) "\n"
                   (mapconcat (lambda (line) (concat (nth 2 line) "\n"))
                              (revu-diff-hunk-lines hunk) "")))
         (revu-diff-file-hunks file) ""))))
   files ""))

(provide 'revu-diff)
;;; revu-diff.el ends here
