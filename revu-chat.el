;;; revu-chat.el --- Hand Annotations off to an agent's chat  -*- lexical-binding: t; -*-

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

;; The chat Export, and the Hand-off that copies it (ADR-0006's
;; amendment).  It is an exporter of its own over the same record as the
;; revdiff one, made for a reviewer who pastes into an agent's chat: it
;; keeps the Annotations on the Review as a whole, says each Kind, and
;; quotes the lines each Annotation is about, so the agent can answer by
;; number and find a line after the numbers shift.
;;
;; Copying is the Hand-off, and it writes the Sidecar: each Annotation
;; copied gets its number at its first copy and is marked as sent, so
;; the next copy carries only what is new or edited since.  It also
;; keeps the diff on screen beside the Sidecar, which is what the Review
;; then marks what is new against (ADR-0005's amendment).  The order is
;; fixed: the write guard first, then the diff, then the Sidecar, then
;; the render, and the kill ring last, so a refusal leaves the
;; reviewer's last kill where it was.

;;; Code:

(require 'seq)
(require 'subr-x)
(require 'revu-anchor)
(require 'revu-annotate)
(require 'revu-diff)
(require 'revu-record)
(require 'revu-render)
(require 'revu-sidecar)

;; The review buffer's state lives in `revu.el', which requires this
;; file; naming it here would be a loading cycle.
(defvar revu--sidecar)
(defvar revu--files)
(declare-function revu-review "revu")
(declare-function revu-render "revu")
(declare-function revu--compare "revu")
(declare-function revu--keep-hand-off-diff "revu")

(defconst revu-chat-quote-limit 10
  "How many lines an item quotes before it is shortened in the middle.")

;;;; The opening line

(defun revu-chat--abbreviated (revision)
  "Return REVISION abbreviated, or REVISION itself when git cannot."
  (or (revu-diff-abbreviate-revision default-directory revision) revision))

(defun revu-chat--subject (source)
  "Return what the chat Export names SOURCE as, in the header\\='s terms.
A range with a typed record says what was typed and the commit read;
any other Source says its kind and what it is against or of."
  (pcase (revu-source-kind source)
    ("range"
     (let ((typed (alist-get 'typed source))
           (head (revu-chat--abbreviated (revu-source-head source))))
       (if typed
           (format "%s..%s at %s"
                   (alist-get 'base typed) (alist-get 'head typed) head)
         (format "%s..%s"
                 (revu-chat--abbreviated (revu-source-base source)) head))))
    ("worktree" (format "worktree vs %s"
                        (revu-chat--abbreviated (revu-source-base source))))
    ("staged" (format "staged vs %s"
                      (revu-chat--abbreviated (revu-source-base source))))
    ("file" (format "file %s" (revu-source-path source)))
    ("patch" (format "patch %s" (revu-patch-digest-prefix source)))
    (kind kind)))

;;;; Items

(defun revu-chat--annotation (placement)
  "Return the Annotation PLACEMENT places."
  (revu-render-placement-annotation placement))

(defun revu-chat--target (placement)
  "Return the Target of the Annotation PLACEMENT places."
  (revu-annotation-target (revu-chat--annotation placement)))

(defun revu-chat--lines (placement)
  "Return (START . END), the lines PLACEMENT is about, or nil for none.
An Annotation found again is about the lines it was found on; one that
was not keeps the lines it was recorded on."
  (let* ((target (revu-chat--target placement))
         (orphaned (null (revu-render-placement-line placement)))
         (start (if orphaned
                    (or (revu-target-line-number target)
                        (revu-target-start target))
                  (revu-render-placement-line placement)))
         (end (pcase (revu-target-kind target)
                ("range" (if orphaned
                             (revu-target-end target)
                           (or (revu-render-placement-end placement) start)))
                (_ start))))
    (when start (cons start (max start end)))))

(defun revu-chat--orphaned-p (placement)
  "Return non-nil when PLACEMENT\\='s line or range was not found again.
A file Annotation on a deleted path is orphaned too, but has no line to
quote, so it counts as not orphaned here."
  (and (member (revu-target-kind (revu-chat--target placement))
               '("line" "range"))
       (eq (revu-render-placement-state placement) 'orphaned)))

(defun revu-chat--sort (placements)
  "Return PLACEMENTS in copy order.
Annotations on the Review come first, then the rest by path, compared as
bytes, and by line, a file Annotation before the lines of its file; two
Annotations on one line keep the order they were made in."
  (let ((key (lambda (placement)
               (let ((path (revu-render-placement-path placement)))
                 (list (if path 1 0)
                       (encode-coding-string (or path "") 'utf-8 t)
                       (or (car (revu-chat--lines placement)) 0)
                       (revu-annotation-id (revu-chat--annotation placement)))))))
    (sort (copy-sequence placements)
          (lambda (a b)
            (let ((ka (funcall key a))
                  (kb (funcall key b)))
              (cond ((/= (nth 0 ka) (nth 0 kb)) (< (nth 0 ka) (nth 0 kb)))
                    ((not (string= (nth 1 ka) (nth 1 kb)))
                     (string< (nth 1 ka) (nth 1 kb)))
                    ((/= (nth 2 ka) (nth 2 kb)) (< (nth 2 ka) (nth 2 kb)))
                    (t (string< (nth 3 ka) (nth 3 kb)))))))))

(defun revu-chat--location (placement)
  "Return what PLACEMENT\\='s item is about, for the item\\='s heading."
  (let* ((target (revu-chat--target placement))
         (path (revu-render-placement-path placement))
         (lines (revu-chat--lines placement))
         (span (and lines (if (= (car lines) (cdr lines))
                              (format "%d" (car lines))
                            (format "%d-%d" (car lines) (cdr lines))))))
    (pcase (revu-target-kind target)
      ("review" "the whole Review")
      ("file" path)
      (_ (if (equal (revu-target-origin target) "removed")
             (format "%s, removed at old line%s %s"
                     path (if (= (car lines) (cdr lines)) "" "s") span)
           (format "%s:%s" path span))))))

(defun revu-chat--diff-lines (placement files)
  "Return the text of the lines of FILES PLACEMENT is about, or nil.
These are the lines the buffer draws: a removed line is looked up by its
old number, every other line by its new one."
  (let* ((path (revu-render-placement-path placement))
         (lines (revu-chat--lines placement))
         (removed (equal (revu-target-origin (revu-chat--target placement))
                         "removed"))
         (file (seq-find (lambda (file)
                           (or (equal (revu-diff-file-path file) path)
                               (equal (revu-diff-file-old-path file) path)))
                         files))
         (found nil))
    (when (and file lines)
      (dolist (hunk (revu-diff-file-hunks file))
        (dolist (line (revu-diff-hunk-lines hunk))
          (pcase-let ((`(,origin ,number ,text) line))
            (when (and (eq removed (equal origin "removed"))
                       (<= (car lines) number (cdr lines)))
              (push (if origin (substring text 1) text) found))))))
    (nreverse found)))

(defun revu-chat--anchor-lines (placement)
  "Return the text PLACEMENT\\='s Annotation was made on, as its Anchor has it.
A range Anchor records its two ends and not what is between them."
  (let ((anchor (revu-annotation-anchor (revu-chat--annotation placement))))
    (cond ((null anchor) nil)
          ((revu-anchor-range-p anchor)
           (let ((start (revu-anchor-line (revu-anchor-start anchor)))
                 (end (revu-anchor-line (revu-anchor-end anchor)))
                 (count (revu-anchor-count anchor)))
             (cond ((<= count 1) (list start))
                   ((= count 2) (list start end))
                   (t (list start (format "[... %d lines ...]" (- count 2))
                            end)))))
          (t (list (revu-anchor-line anchor))))))

(defun revu-chat--shorten (lines)
  "Return LINES shortened in the middle when there are more than the limit."
  (let ((count (length lines))
        (kept (/ revu-chat-quote-limit 2)))
    (if (<= count revu-chat-quote-limit)
        lines
      (append (seq-take lines kept)
              (list (format "[... %d lines ...]" (- count (* 2 kept))))
              (last lines kept)))))

(defun revu-chat--content-lines (placement content)
  "Return the lines of CONTENT PLACEMENT is about, or nil when it has none.
CONTENT is what PLACEMENT was located in, so a quote and the line number
beside it always come from the same text."
  (when-let* ((content content)
              (lines (revu-chat--lines placement))
              (all (split-string content "\n")))
    (when (and (cdr all) (equal (car (last all)) ""))
      (setq all (butlast all)))
    (when (<= (cdr lines) (length all))
      (seq-subseq all (1- (car lines)) (cdr lines)))))

(defun revu-chat--item (placement number located)
  "Return the text of PLACEMENT\\='s item, numbered NUMBER.
LOCATED is the text of the lines it is about, read where it was located,
or nil when there was none to read."
  (let* ((annotation (revu-chat--annotation placement))
         (opening (format "%d. " number))
         (indent (make-string (length opening) ?\s))
         (kind (revu-target-kind (revu-chat--target placement)))
         (orphaned (revu-chat--orphaned-p placement))
         (quoted (when (member kind '("line" "range"))
                   (if orphaned
                       (revu-chat--anchor-lines placement)
                     (or located (revu-chat--anchor-lines placement)))))
         (body (string-trim-right (revu-annotation-body annotation) "\n+")))
    (concat opening
            (format "[%s] %s" (revu-annotation-kind annotation)
                    (revu-chat--location placement))
            "\n"
            (when orphaned
              (concat indent "Not found any more; it was made on:\n"))
            (mapconcat (lambda (line) (concat indent "> " line "\n"))
                       (revu-chat--shorten quoted) "")
            (unless (string-empty-p body)
              (mapconcat (lambda (line)
                           (if (string-empty-p line) "\n" (concat indent line "\n")))
                         (split-string body "\n") "")))))

(defun revu-chat-text (review placements files root)
  "Return the chat Export of PLACEMENTS, numbered as REVIEW numbers them.
PLACEMENTS are in copy order.  Each quote is read from the content its
Placement was located in under ROOT, and for a patch, which has no
content, from FILES, the parsed Source the buffer draws."
  (let* ((source (revu-review-source review))
         (patch (equal (revu-source-kind source) "patch"))
         (cache (make-hash-table :test #'equal))
         (numbers (make-hash-table :test #'equal)))
    (seq-doseq (annotation (revu-review-annotations review))
      (puthash (revu-annotation-id annotation)
               (revu-annotation-number annotation) numbers))
    (concat "Review of " (revu-chat--subject source) "\n"
            (mapconcat
             (lambda (placement)
               (concat "\n"
                       (revu-chat--item
                        placement
                        (gethash (revu-annotation-id
                                  (revu-chat--annotation placement))
                                 numbers)
                        (if patch
                            (revu-chat--diff-lines placement files)
                          (revu-chat--content-lines
                           placement
                           (revu-annotate-located-content
                            root source placement cache))))))
             placements ""))))

;;;; The Hand-off

;;;###autoload
(defun revu-hand-off (&optional all)
  "Copy the Annotations not yet handed over, for an agent\\='s chat.
With ALL, interactively a prefix argument, copy every Annotation not
settled.  A settled one is never copied, with or without ALL.  Each
one copied is given a number at its first copy and marked as sent, in
the Sidecar, before the text goes on the kill ring.  The diff on screen
is kept beside the Sidecar first, for a worktree, staged or range
Review, and what is new since is marked against it.  Return the text
copied, or nil when there is nothing to copy: then nothing is written
and the kill ring is left alone.  Signal `revu-sidecar-changed' when the
Sidecar changed on disk; then too nothing is written or copied, the
kept diff included."
  (interactive "P")
  (let* ((review (revu-review))
         (chosen (seq-filter
                  (lambda (placement)
                    (let ((annotation (revu-chat--annotation placement)))
                      (and (not (revu-annotation-settled annotation))
                           (or all (not (revu-annotation-sent annotation))))))
                  (revu-chat--sort
                   (revu-annotate-placements review default-directory)))))
    (if (null chosen)
        (progn
          (cond
           ((seq-empty-p (revu-review-annotations review))
            (message "Nothing to hand off: the Review has no Annotations"))
           ((seq-every-p #'revu-annotation-settled
                         (revu-review-annotations review))
            (message "Nothing to hand off: every Annotation is settled"))
           ((seq-some #'revu-annotation-settled (revu-review-annotations review))
            (message "Nothing to hand off: every Annotation not settled has \
been handed over (a prefix argument copies those again)"))
           (t
            (message "Nothing to hand off: every Annotation has been handed over \
\(a prefix argument copies them all)")))
          nil)
      (let* ((handed (revu-review-hand-off
                      review
                      (mapcar (lambda (placement)
                                (revu-annotation-id
                                 (revu-chat--annotation placement)))
                              chosen)))
             (text (revu-chat-text handed chosen revu--files default-directory)))
        (revu-sidecar-ensure-unchanged revu--sidecar)
        (revu--keep-hand-off-diff)
        (revu-sidecar-write revu--sidecar handed)
        (revu--compare)
        (revu-render)
        (kill-new text)
        (message "Handed off %d Annotation%s; the text is on the kill ring"
                 (length chosen) (if (= (length chosen) 1) "" "s"))
        text))))

(provide 'revu-chat)
;;; revu-chat.el ends here
