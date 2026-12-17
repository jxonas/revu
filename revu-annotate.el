;;; revu-annotate.el --- Add, edit and delete Annotations  -*- lexical-binding: t; -*-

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

;; The reviewer's loop: annotate the line at point, the region, the hunk,
;; the file, or the Review itself; then edit or delete what is there.
;;
;; Every mutation runs in one order and finishes before the command
;; returns: the Anchor is taken from the file content the Target names,
;; the record is updated, the Sidecar is written atomically, and only
;; then is the buffer rendered again (ADR-0002, ADR-0005).  There is no
;; save step and nothing deferred, because the Sidecar is the review
;; state rather than a flush of it.
;;
;; A hunk Annotation is a `range' over the hunk, not a Target kind of its
;; own (ADR-0003), and so is an Annotation on a region.  Both pick one
;; Origin -- the added lines when the selection has any, else the removed
;; ones, else context -- so a range's endpoints are counted in one file's
;; numbers, which is what the revdiff Export needs of them.
;;
;; This file also derives where each Annotation of a Review renders now:
;; it runs the Anchor ladder over today's file content and reports the
;; line each Annotation belongs on and the state derived for it.  That
;; state is derived on every render and never persisted (ADR-0003).

;;; Code:

(require 'cl-lib)
(require 'magit-section)
(require 'seq)
(require 'string-edit)
(require 'subr-x)
(require 'revu-anchor)
(require 'revu-diff)
(require 'revu-record)
(require 'revu-render)
(require 'revu-sidecar)
(require 'revu-since)

;; The review buffer's state and its render live in `revu.el', which
;; requires this file; naming them here would be a loading cycle.
(defvar revu--sidecar)
(declare-function revu-render "revu")
(declare-function revu-review "revu")

;;;; Reading the file content an Anchor is taken in

(defun revu-annotate--file-content (root path)
  "Return the content of PATH under ROOT, or nil when there is no such file."
  (let ((file (expand-file-name path root)))
    (when (file-regular-p file)
      (with-temp-buffer
        (insert-file-contents file)
        (buffer-string)))))

(defun revu-annotate--head-content (root source path)
  "Return the content of PATH under ROOT on the head side of SOURCE.
An Anchor has to record the line the reviewer pointed at, so it is read
from the same content the diff was generated from: the worktree for a
worktree Review, the index for a staged one, and the head Revision for a
range.  Reading a staged or ranged line out of the worktree would bake in
whatever the worktree has drifted to since, which is a line the reviewer
never saw."
  (pcase (revu-source-kind source)
    ("staged" (revu-diff-show-file root "" path))
    ("range" (let ((head (revu-source-head source)))
               (and head (revu-diff-show-file root head path))))
    (_ (revu-annotate--file-content root path))))

(defun revu-annotate--anchor-content (root source path origin)
  "Return the content a Target on PATH with ORIGIN is anchored in.
PATH is read under ROOT, and SOURCE says what the diff was taken against.
A removed line is not on the new side at all, so its Anchor is taken in
the base blob the Source was diffed against; every other line is anchored
in what the Source's own head shows (ADR-0003).  Return nil when there is
nothing to anchor in -- the file is gone, or the Source records no
Revision revu can read.

A patch anchors in nothing, on either side.  It may have been taken on
another machine, so there is no content here to search, and it is
immutable, so there is nothing that can drift: its Annotations carry no
Anchor and re-locate at the line they were recorded on (ADR-0003\\='s
patch amendment)."
  (if (equal (revu-source-kind source) "patch")
      nil
    (if (equal origin "removed")
        (let ((base (revu-source-base source)))
          (and base (revu-diff-show-file root base path)))
      (revu-annotate--head-content root source path))))

(defun revu-annotate--anchor (root source target)
  "Return the Anchor that re-locates TARGET, or nil when it needs none.
The content it is taken in is read under ROOT, for the Review over SOURCE.
A file or Review Target names no line and carries no Anchor."
  (let* ((path (revu-target-path target))
         (kind (revu-target-kind target))
         (content (and path (member kind '("line" "range"))
                       (revu-annotate--anchor-content
                        root source path (revu-target-origin target)))))
    (when content
      (if (equal kind "line")
          (revu-anchor-create content (revu-target-line-number target))
        (revu-anchor-create-range content
                                  (revu-target-start target)
                                  (revu-target-end target))))))

;;;; Where an Annotation renders, and the state derived for it

(defun revu-annotate--cached (cache key read)
  "Return what READ gives for KEY, remembering it in CACHE.
One render asks for a file's content once however many Annotations it
carries.  A file that is not there caches its absence too, so a missing
path is not read again for every Annotation on it."
  (let ((cached (gethash key cache 'revu-annotate--unread)))
    (if (eq cached 'revu-annotate--unread)
        (setf (gethash key cache) (funcall read))
      cached)))

(defun revu-annotate--current-content (root source path)
  "Return PATH as it stands today for SOURCE under ROOT, or nil.
That is what `revu-annotate--head-content' reads, so a Placement is
resolved against what the reviewer read: a range's head and a staged
Source's index, whatever the disk holds, and the file on disk for every
other Source (ADR-0003\\='s range and staged amendments)."
  (revu-annotate--head-content root source path))

(defun revu-annotate--content-of (cache root source path)
  "Return PATH as it stands today for SOURCE under ROOT, cached in CACHE."
  (revu-annotate--cached
   cache (cons 'current path)
   (lambda () (and path (revu-annotate--current-content root source path)))))

(defun revu-annotate-locate-on-disk (root source path line)
  "Return where LINE of PATH, as SOURCE has it today, is on disk under ROOT.
That is a cons of the path and the line in the file on disk, or nil when
the file or the line is not there.  LINE nil stands for the whole file,
which is found at its first line.  A range is located in its head and a
staged Source in the index, so the line is re-located from that content
into the file on disk with the Anchor search.  A range follows a rename
made since the head, and a staged Source one git sees between the index
and the worktree (ADR-0003\\='s range and staged amendments).  Every
other Source is located on disk already, so its PATH and LINE come back
as they are when the file is there, and LINE is not checked."
  (if (not (member (revu-source-kind source) '("range" "staged")))
      (and (file-regular-p (expand-file-name path root))
           (cons path (or line 1)))
    (let* ((resolution
            (if (equal (revu-source-kind source) "staged")
                (cdar (revu-diff-resolve-on-disk root (list path)))
              (let ((head (revu-source-head source)))
                (and head
                     (cdar (revu-diff-resolve-paths
                            root (revu-source-worktree head)
                            (list path)))))))
           (disk-path (pcase resolution
                        ('present path)
                        (`(renamed . ,renamed) renamed)))
           (disk-content (and disk-path
                              (revu-annotate--file-content root disk-path))))
      (cond
       ((null disk-content) nil)
       ((null line) (cons disk-path 1))
       (t (let* ((head-content (revu-annotate--head-content root source path))
                 (located (and head-content
                               (revu-anchor-locate
                                disk-content
                                (revu-anchor-create head-content line)
                                line))))
            (and (car located) (cons disk-path (car located)))))))))

(defun revu-annotate--base-content-of (cache root source path)
  "Return the base blob of PATH for SOURCE under ROOT, remembering it in CACHE."
  (revu-annotate--cached
   cache (cons 'base path)
   (lambda ()
     (let ((base (revu-source-base source)))
       (and base path (revu-diff-show-file root base path))))))

(defun revu-annotate--anchored-content (cache root source target path)
  "Return the content an Anchor on TARGET is located in, or nil.
That is the base blob of TARGET\\='s recorded path for a removed line,
and PATH, where that path stands today, for any other.  CACHE, ROOT and
SOURCE are as `revu-annotate--content-of' takes them."
  (if (equal (revu-target-origin target) "removed")
      (revu-annotate--base-content-of cache root source
                                      (revu-target-path target))
    (revu-annotate--content-of cache root source path)))

(defun revu-annotate--resolved-path (recorded resolutions)
  "Return where RECORDED stands today, given RESOLUTIONS.
A renamed path resolves to its new name; every other path is itself.
The Target's own path is never rewritten (ADR-0004): it is what a removed
line is read from, so it has to keep saying where the line came from."
  (let ((resolution (alist-get recorded resolutions nil nil #'equal)))
    (if (eq (car-safe resolution) 'renamed) (cdr resolution) recorded)))

(defun revu-annotate--locate (annotation root source resolutions cache)
  "Locate ANNOTATION against today\\='s content.  Return (LINE END STATE).
ROOT is the project root, SOURCE the Review\\='s Source, RESOLUTIONS what
became of each recorded path, and CACHE the content read so far.  LINE is
the line the Annotation belongs on now, or nil when it was not found, and
END the last line of a range, which only a range has; STATE is `fresh',
`moved' or `orphaned'."
  (let* ((target (revu-annotation-target annotation))
         (recorded (revu-target-path target))
         (resolution (alist-get recorded resolutions nil nil #'equal))
         (path (revu-annotate--resolved-path recorded resolutions))
         (origin (revu-target-origin target))
         (anchor (revu-annotation-anchor annotation))
         (removed (equal origin "removed"))
         (content (revu-annotate--anchored-content cache root source
                                                   target path)))
    (pcase (revu-target-kind target)
      ((or "review" "file")
       (list nil nil (if (eq resolution 'deleted) 'orphaned 'fresh)))
      ((guard (null anchor))
       ;; An Annotation an agent appended may carry no Anchor at all; its
       ;; recorded lines are then all there is to go on.
       (list (or (revu-target-line-number target) (revu-target-start target))
             (revu-target-end target)
             'fresh))
      ("line"
       (let ((located
              (if removed
                  (revu-anchor-locate-removed
                   content (revu-annotate--content-of cache root source path) anchor
                   (revu-target-line-number target))
                (if content
                    (revu-anchor-locate content anchor
                                        (revu-target-line-number target))
                  (cons nil 'orphaned)))))
         (list (car located) nil (cdr located))))
      ("range"
       (if (null content)
           (list nil nil 'orphaned)
         (let ((located (revu-anchor-locate-range content anchor
                                                  (revu-target-start target)
                                                  (revu-target-end target))))
           (list (car-safe (car located)) (cdr-safe (car located))
                 (cdr located))))))))

(defun revu-annotate--touched-p (annotation located content path since)
  "Return non-nil when ANNOTATION is touched since the Hand-off.
Only an Annotation on a line or a range, handed over and not settled,
can be touched.  It is touched when its Anchor was orphaned, its text
is no longer at the line LOCATED puts it on, or one of its lines is new
since the Hand-off.  LOCATED is (LINE END STATE) as
`revu-annotate--locate' returns it, CONTENT what it was located in, PATH
the path it belongs to now, and SINCE the comparison with the Hand-off,
or nil when there is none."
  (let* ((target (revu-annotation-target annotation))
         (anchor (revu-annotation-anchor annotation))
         (line (nth 0 located))
         (end (nth 1 located)))
    (and (revu-annotation-sent annotation)
         (not (revu-annotation-settled annotation))
         (member (revu-target-kind target) '("line" "range"))
         (or (eq (nth 2 located) 'orphaned)
             (and anchor content
                  (not (revu-anchor-text-at-p content anchor line end)))
             (and since line
                  ;; SINCE keys a new line as added or removed.  A context
                  ;; line is numbered in today's file, as an added line is.
                  (let ((origin (if (equal (revu-target-origin target) "removed")
                                    "removed"
                                  "added")))
                    (seq-some (lambda (number)
                                (revu-since-line-new-p since path number origin))
                              (number-sequence line (or end line)))))))))

(defun revu-annotate-placements (review root &optional since)
  "Return where every Annotation of REVIEW renders under ROOT.
Each is a `revu-render-placement': the Annotation, the path it belongs to
now, the line the Anchor was re-located to, its Origin, the state
derived for it, and whether it is touched since the Hand-off.  SINCE is
the comparison with the Hand-off that says which lines are new, or nil
when there is none; without it an Annotation is touched only when its
text has gone from its line or its Anchor was orphaned.  Nothing here
is written to the Sidecar; a stored state is a lie as soon as the file
is edited outside Emacs \(ADR-0003)."
  (let ((annotations (revu-review-annotations review)))
    (when (> (seq-length annotations) 0)
      (let* ((source (revu-review-source review))
             (paths (seq-uniq
                     (seq-remove
                      #'null
                      (seq-map (lambda (annotation)
                                 (revu-target-path
                                  (revu-annotation-target annotation)))
                               annotations))))
             (resolutions (revu-diff-resolve-paths root source (append paths nil)))
             (cache (make-hash-table :test #'equal)))
        (seq-map
         (lambda (annotation)
           (let* ((target (revu-annotation-target annotation))
                  (recorded (revu-target-path target))
                  (path (revu-annotate--resolved-path recorded resolutions))
                  (located (revu-annotate--locate annotation root source
                                                  resolutions cache)))
             (revu-render-placement-create
              :annotation annotation
              :path path
              :line (nth 0 located)
              :end (nth 1 located)
              :origin (revu-target-origin target)
              :state (nth 2 located)
              :touched (revu-annotate--touched-p
                        annotation located
                        ;; Read once already, by the ladder: this is the
                        ;; cache's copy.
                        (revu-annotate--anchored-content cache root source
                                                         target path)
                        path since))))
         (append annotations nil))))))

(defun revu-annotate-located-content (root source placement cache)
  "Return the content PLACEMENT\\='s Annotation was located in, or nil.
ROOT is the project root, SOURCE the Review\\='s Source and CACHE a hash
table one caller shares across Placements.  It is the content the
Anchor ladder ran over: the base blob of the recorded path for a
removed line, and the path as it stands today for any other.  A patch
has none, since it anchors in nothing."
  (unless (equal (revu-source-kind source) "patch")
    (revu-annotate--anchored-content
     cache root source
     (revu-annotation-target (revu-render-placement-annotation placement))
     (revu-render-placement-path placement))))

;;;; Asking the reviewer

(defun revu-annotate--read-kind ()
  "Return the Kind the reviewer means by the Annotation they are writing.
The choice is asked for outright: what a reviewer means by an Annotation
is the one thing an agent reading it cannot guess."
  (completing-read "Kind: " revu-annotation-kinds nil t))

(defun revu-annotate--read-body (&optional initial)
  "Return the Annotation body the reviewer writes, starting from INITIAL.
The body is written in an ordinary buffer, which the reviewer leaves by
keeping what they wrote or by dropping it, because an Annotation is prose
rather than a minibuffer answer.  An empty body is refused: it says
nothing."
  (let ((body (string-trim-right
               (read-string-from-buffer
                ";; Write the Annotation.  C-c C-c to keep it, C-c C-k to drop it."
                (or initial "")))))
    (when (string-empty-p body)
      (user-error "An empty Annotation says nothing; nothing was written"))
    body))

;;;; What the reviewer is pointing at

(defun revu-annotate--target-at-point ()
  "Return the (PATH LINE ORIGIN) of the Source line point is on.
Signal a `user-error' when point is not on one."
  (or (get-text-property (line-beginning-position) 'revu-target)
      (user-error "Point is not on a line of the Source")))

(defun revu-annotate--lines-between (beginning end)
  "Return the (PATH LINE ORIGIN) of every Source line between BEGINNING and END.
Anything else the region covers -- headings, and the Annotation sections
already rendered between the lines -- carries no Target and is passed
over (ADR-0011)."
  (let ((lines nil))
    (save-excursion
      (goto-char beginning)
      (goto-char (line-beginning-position))
      (while (< (point) end)
        (let ((line (get-text-property (point) 'revu-target)))
          (when line (push line lines)))
        (forward-line 1)))
    (nreverse lines)))

(defun revu-annotate--range-target (lines)
  "Return the range Target covering LINES, in the shape they are collected in.
The lines of one file take part, and of those the added ones when there
are any, else the removed ones, else the context: a range is counted in
one file's numbers, and the added Origin is the one the Export renders
a mixed selection over."
  (unless lines
    (user-error "No line of the Source is selected"))
  (let* ((path (nth 0 (car lines)))
         (same (seq-filter (lambda (line) (equal (nth 0 line) path)) lines))
         (origin (seq-find (lambda (candidate)
                             (seq-find (lambda (line)
                                         (equal (nth 2 line) candidate))
                                       same))
                           '("added" "removed" "context")))
         (numbers (seq-map (lambda (line) (nth 1 line))
                           (seq-filter (lambda (line)
                                         (equal (nth 2 line) origin))
                                       same))))
    (revu-target-range path (apply #'min numbers) (apply #'max numbers) origin)))

(defun revu-annotate--section (class what)
  "Return the section of CLASS at point, or the one containing it.
WHAT names it in the `user-error' raised when point is in no such
section."
  (let ((section (magit-current-section)))
    (while (and section (not (object-of-class-p section class)))
      (setq section (oref section parent)))
    (or section (user-error "Point is not in %s" what))))

;;;; Mutating the Review

(defun revu-annotate--write (review)
  "Write REVIEW to the Sidecar of the current review buffer, then render it.
The write has landed on disk by the time this returns: an Annotation the
reviewer wrote is in the file an agent reads before the command that
wrote it is over (ADR-0002)."
  (revu-sidecar-write revu--sidecar review)
  (revu-render))

(defun revu-annotate--add (kind body target)
  "Add an Annotation of KIND carrying BODY on TARGET to the current Review.
The Anchor is taken first, the record next, the Sidecar after that, and
the buffer is rendered last."
  (let* ((review (revu-review))
         (root default-directory)
         (anchor (revu-annotate--anchor root (revu-review-source review) target))
         (annotation (revu-annotation-create kind target body anchor)))
    (revu-annotate--write (revu-review-add-annotation review annotation))
    annotation))

(defun revu-annotate--annotation-at-point ()
  "Return the Annotation of the section point is in.
Signal a `user-error' when point is in no Annotation section -- a
section is what makes an Annotation addressable (ADR-0008)."
  (let ((id (oref (revu-annotate--section 'revu-annotation-section
                                          "an Annotation")
                  value)))
    (or (revu-review-annotation (revu-review) id)
        (user-error "The Annotation %s is not in this Review any more" id))))

;;;; The commands

;;;###autoload
(defun revu-annotate-line (&optional kind body)
  "Annotate the line of the Source point is on, with KIND and BODY.
Both are asked for when they are not given."
  (interactive)
  (let* ((line (revu-annotate--target-at-point))
         (target (revu-target-line (nth 0 line) (nth 1 line) (nth 2 line))))
    (revu-annotate--add (or kind (revu-annotate--read-kind))
                        (or body (revu-annotate--read-body))
                        target)))

;;;###autoload
(defun revu-annotate-range (beginning end &optional kind body)
  "Annotate the Source lines between BEGINNING and END, with KIND and BODY.
Interactively, that is the region.  The Annotation is on a range Target,
which is what a run of lines is; KIND and BODY are asked for when they
are not given."
  (interactive "r")
  (let ((target (revu-annotate--range-target
                 (revu-annotate--lines-between beginning end))))
    (revu-annotate--add (or kind (revu-annotate--read-kind))
                        (or body (revu-annotate--read-body))
                        target)))

;;;###autoload
(defun revu-annotate-hunk (&optional kind body)
  "Annotate the hunk point is in, with KIND and BODY.
A hunk Annotation is a range over the hunk's lines rather than a Target
kind of its own (ADR-0003)."
  (interactive)
  (let ((section (revu-annotate--section 'revu-hunk-section "a hunk")))
    (revu-annotate-range (oref section start) (oref section end) kind body)))

;;;###autoload
(defun revu-annotate-file (&optional kind body)
  "Annotate the whole file point is in, with KIND and BODY."
  (interactive)
  (let ((path (oref (revu-annotate--section 'revu-file-section "a file") value)))
    (revu-annotate--add (or kind (revu-annotate--read-kind))
                        (or body (revu-annotate--read-body))
                        (revu-target-file path))))

;;;###autoload
(defun revu-annotate-review (&optional kind body)
  "Annotate the Review as a whole, with KIND and BODY.
This is what the reviewer has to say about the change rather than about
any line of it."
  (interactive)
  (revu-annotate--add (or kind (revu-annotate--read-kind))
                      (or body (revu-annotate--read-body))
                      (revu-target-review)))

(defun revu-annotate--annotated-section ()
  "Return the section at point that an Annotation could be made on.
An Annotation section is passed over rather than answered with: an
Annotation is not a Target, so what point is on when it is standing on
one is whatever the Annotation is rendered under.  That is the header for
an Annotation on the Review, and the file heading for one on a whole
file."
  (let ((section (magit-current-section)))
    (while (object-of-class-p section 'revu-annotation-section)
      (setq section (oref section parent)))
    section))

;;;###autoload
(defun revu-annotate (&optional kind body)
  "Annotate what point is on, with KIND and BODY.
An active region is a range and a Source line is a line.  Off the Source,
what point is in answers: the header at the top of the buffer is the
Review as a whole, and a file heading is the file.  It is the section
point is in and not one above it, so `a' never widens an Annotation
past what the reviewer is looking at; `f' and `R' are the explicit
routes to the file and the Review from anywhere.

Point on nothing annotatable falls through to the line, which says so."
  (interactive)
  (let ((section (revu-annotate--annotated-section)))
    (cond ((use-region-p)
           (revu-annotate-range (region-beginning) (region-end) kind body))
          ((get-text-property (line-beginning-position) 'revu-target)
           (revu-annotate-line kind body))
          ((object-of-class-p section 'revu-header-section)
           (revu-annotate-review kind body))
          ((object-of-class-p section 'revu-file-section)
           (revu-annotate-file kind body))
          (t (revu-annotate-line kind body)))))

;;;###autoload
(defun revu-annotate-edit (&optional body)
  "Rewrite the body of the Annotation point is in as BODY.
BODY is written in a buffer holding what the Annotation says now when it
is not given.  The Target and the Anchor stand: the reviewer is saying
the same thing better, not saying it about somewhere else."
  (interactive)
  (let* ((annotation (revu-annotate--annotation-at-point))
         (body (or body
                   (revu-annotate--read-body (revu-annotation-body annotation)))))
    (revu-annotate--write
     (revu-review-replace-annotation
      (revu-review) (revu-annotation-set-body annotation body)))))

;;;###autoload
(defun revu-annotate-settle ()
  "Settle the Annotation point is in, or unsettle it when it is settled.
Settled is the reviewer\\='s assertion that the Annotation needs nothing
more (ADR-0007\\='s amendment): it is drawn folded and dimmed, and left
out of every Export (ADR-0006\\='s amendment).  Nothing else changes, so
an Annotation settled before it was ever handed over is not handed over
while it stays settled, and one unsettled is as handed over as it was.
Only the reviewer settles: revu never does it by itself, and a Reply
does not."
  (interactive)
  (let* ((section (revu-annotate--section 'revu-annotation-section
                                          "an Annotation"))
         (annotation (revu-annotate--annotation-at-point))
         (settled (not (revu-annotation-settled annotation))))
    (revu-sidecar-write revu--sidecar
                        (revu-review-replace-annotation
                         (revu-review)
                         (revu-annotation-set-settled annotation settled)))
    ;; Whether the Annotation is folded is now the Review's to decide, so
    ;; the fold magit-section remembers for it goes; one the reviewer
    ;; opens afterwards is remembered again like any other.
    (revu-render-forget-visibility section)
    (revu-render)
    (message (if settled "Settled" "Unsettled"))))

;;;###autoload
(defun revu-annotate-delete ()
  "Delete the Annotation point is in from the Review."
  (interactive)
  (let ((annotation (revu-annotate--annotation-at-point)))
    (revu-annotate--write
     (revu-review-remove-annotation (revu-review)
                                    (revu-annotation-id annotation)))))

(provide 'revu-annotate)
;;; revu-annotate.el ends here
