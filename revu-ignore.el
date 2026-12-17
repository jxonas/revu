;;; revu-ignore.el --- Hide the paths a repository says are not worth reading  -*- lexical-binding: t; -*-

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

;; An Ignored path is one the repository's `.review/ignore' -- legu's
;; ignore list -- says is not worth reading, and a Review of a diff hides
;; it by default.  Hiding it is a view filter like hide-reviewed and
;; annotated-only, and composes with them through the render's KEEP-P:
;; it is not a Narrowing.  The Source, the Review and its Sidecar go on
;; holding every path, the header counts what is hidden, and the Export,
;; which renders the Review rather than the buffer (ADR-0006), still
;; carries the Annotations on an Ignored path.
;;
;; A plain file is never hidden: the reviewer who opened one asked for
;; that file by name.

;;; Code:

(require 'seq)
(require 'revu-diff)
(require 'revu-record)
(require 'revu-render)

;; The review buffer's state lives in `revu.el', which requires this
;; file; naming it here would be a loading cycle.
(defvar revu--files)
(declare-function revu-render "revu")

;; The `revu' customization group is defined in `revu.el', which is
;; loaded after this file; a group is only a symbol either way.
(defcustom revu-hide-ignored t
  "Whether a Review opens with its Ignored paths hidden.
An Ignored path is one `.review/ignore' matches.  `revu-ignore-toggle'
shows or hides them again in one buffer, whatever this says."
  :type 'boolean
  :group 'revu)

(defvar-local revu-ignore-hidden nil
  "Non-nil while this review buffer leaves its Ignored paths out.")

(defvar-local revu-ignore--memo nil
  "The Ignored paths of this buffer\\='s files, as (FILES . PATHS).
Asking git on every render would make each keystroke a git call, and the
answer changes only with the files: a reload reads them anew.")

(defun revu-ignore-paths (source root)
  "Return the paths of this buffer\\='s files that are Ignored under ROOT.
SOURCE is the Source they were read from; a plain file has none."
  (unless (equal (revu-source-kind source) "file")
    (unless (eq (car revu-ignore--memo) revu--files)
      (setq revu-ignore--memo
            (cons revu--files
                  (revu-diff-ignored-paths
                   root (mapcar #'revu-diff-file-path revu--files)))))
    (cdr revu-ignore--memo)))

(defun revu-ignore-hidden-paths (source root)
  "Return the paths the current buffer hides for being Ignored.
SOURCE and ROOT are as `revu-ignore-paths' reads them."
  (when revu-ignore-hidden
    (revu-ignore-paths source root)))

(defun revu-ignore-keep-p (hidden keep-p)
  "Return KEEP-P with the paths in HIDDEN left out as well.
KEEP-P is the predicate `revu-render-diff' reads, or nil for the whole
Source, and the result is nil too while nothing is HIDDEN."
  (if (null hidden)
      keep-p
    (lambda (value placements)
      (and (not (member (revu-render-value-path value) hidden))
           (or (null keep-p) (funcall keep-p value placements))))))

(defun revu-ignore-figure (hidden placements hidden-files)
  "Return the header figure for HIDDEN, the paths hidden for being Ignored.
It is (COUNT ANNOTATED ADDED REMOVED): how many there are, how many of
them PLACEMENTS put an Annotation on, and how many lines HIDDEN-FILES,
the files at those paths, add and remove.  Nil while nothing is hidden."
  (when hidden
    (pcase-let ((`(,_ ,added ,removed) (revu-diff-size hidden-files)))
      (list (length hidden)
            (seq-count (lambda (path)
                         (seq-find (lambda (placement)
                                     (equal (revu-render-placement-path placement)
                                            path))
                                   placements))
                       hidden)
            added removed))))

(defun revu-ignore-split (hidden files)
  "Split FILES by HIDDEN into (COUNTED . HIDDEN-FILES).
COUNTED are the files whose path is not in HIDDEN, the ones a header
counts, and HIDDEN-FILES the rest, each list in FILES order."
  (let ((counted nil)
        (hidden-files nil))
    (dolist (file files)
      (if (member (revu-diff-file-path file) hidden)
          (push file hidden-files)
        (push file counted)))
    (cons (nreverse counted) (nreverse hidden-files))))

;;;###autoload
(defun revu-ignore-toggle ()
  "Leave the Ignored paths out of the buffer, or put them back."
  (interactive)
  (setq revu-ignore-hidden (not revu-ignore-hidden))
  (revu-render)
  (message "Ignored paths are %s" (if revu-ignore-hidden "hidden" "shown")))

(provide 'revu-ignore)
;;; revu-ignore.el ends here
