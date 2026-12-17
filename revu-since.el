;;; revu-since.el --- What is new since the Hand-off  -*- lexical-binding: t; -*-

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

;; A Hand-off keeps the diff as it was then, beside the Sidecar
;; (ADR-0005's amendment), and this file says what the diff on screen
;; has that one did not: a line, or the hunk holding it, that is new
;; since the Hand-off.  It is derived and never persisted, as Anchor
;; state is.
;;
;; The kept diff goes through the parser the Source goes through.
;; Files are paired by path, following a rename through the old path,
;; and the added and removed lines of each pair are aligned in order by
;; Origin and text: removed lines with removed lines, from the file under
;; the old path, and added lines with added lines, from the file under
;; the path, so a hunk git regrouped around an edited context line, or a
;; rename staged since, still finds every line it had.  Context lines
;; and line numbers take no part, so a hunk that only shifted in the file
;; has every line partnered.  A line with no partner is new.  A hunk
;; none of whose changed lines has a partner is new; one with some
;; partnered and some not, or one whose partners are in an old hunk
;; that lost lines, is changed; the rest are unchanged.  An old hunk
;; with no partner at all is gone: counted, and never drawn.
;;
;; The same comparison is a view filter, like annotated-only,
;; hide-reviewed and hide-Ignored: `c' leaves out every hunk unchanged
;; since the Hand-off, keeps one that holds an Annotation not yet
;; settled, and composes with the other filters through the render's
;; KEEP-P.

;;; Code:

(require 'cl-lib)
(require 'seq)
(require 'revu-diff)
(require 'revu-record)

;; `revu.el', `revu-render.el' and `revu-ignore.el' all load this file,
;; so requiring them here would be a loading cycle.
(defvar revu--since)
(declare-function revu-render "revu")
(declare-function revu-review "revu")
(declare-function revu-ignore-hidden-paths "revu-ignore" (source root))
(declare-function revu-render-placement-annotation "revu-render" (placement))

(cl-defstruct (revu-since (:constructor revu-since--create)
                          (:copier nil))
  "What the diff on screen has that the diff at the Hand-off did not.
LINES holds every new line, keyed by its file\\='s path, its Origin and
its number, as the render numbers it.  HUNKS holds the state of every
hunk that is not unchanged, `new' or `changed', keyed by its path and
its header.  COUNTS-BY-PATH holds, for each path, how many of its hunks
are changed, new and gone, as a list of the three; a gone hunk counts
under the path it had at the Hand-off.  FILES holds the path of every
file with no hunks, such as a binary file or a pure rename, that the
diff at the Hand-off does not have the same."
  lines hunks counts-by-path files)

(defun revu-since--count (since path state)
  "Count one more hunk of PATH in STATE on SINCE."
  (let ((counts (or (gethash path (revu-since-counts-by-path since))
                    (list 0 0 0)))
        (slot (pcase state ('changed 0) ('new 1) ('gone 2))))
    (setf (nth slot counts) (1+ (nth slot counts)))
    (puthash path counts (revu-since-counts-by-path since))))

(defun revu-since--changed-lines (file origin)
  "Return the lines of FILE whose Origin is ORIGIN, in diff order.
Each is (TEXT HUNK LINE): TEXT is what two diffs align it by, HUNK the
index of its hunk in FILE, and LINE the parsed line itself."
  (let ((found nil))
    (seq-do-indexed
     (lambda (hunk index)
       (dolist (line (revu-diff-hunk-lines hunk))
         (when (equal (car line) origin)
           (push (list (nth 2 line) index line) found))))
     (revu-diff-file-hunks file))
    (nreverse found)))

(defconst revu-since-table-limit 4000000
  "The most alignment-table cells one comparison may fill.
Two thousand changed lines of one Origin on each side fill it, in a
seventh of a second and some thirty megabytes.  A middle that would
fill more cells than are left is aligned greedily, in time and memory
that grow with the lines and no faster.")

(defun revu-since--align-greedily (old-keys new-keys front rows columns
                                           partners)
  "Pair the middle ROWS of OLD-KEYS with the middle COLUMNS of NEW-KEYS.
The middle starts at FRONT in both.  Each new line takes the first old
line with its key after the last one taken, found through an index from
key to positions, so the pairs keep the order of both, though they need
not be as many as the table would find; each position is visited
once.  Fill PARTNERS, a vector over NEW-KEYS."
  (let ((waiting (make-hash-table :test #'equal))
        (last -1))
    (cl-loop for i from (+ front rows -1) downto front do
             (push i (gethash (aref old-keys i) waiting)))
    (cl-loop for j from front below (+ front columns) do
             (let ((queue (gethash (aref new-keys j) waiting)))
               (while (and queue (<= (car queue) last))
                 (setq queue (cdr queue)))
               (when queue
                 (aset partners j (car queue))
                 (setq last (car queue)
                       queue (cdr queue)))
               (puthash (aref new-keys j) queue waiting)))))

(defun revu-since--align (old-keys new-keys budget)
  "Return the partners of the vectors OLD-KEYS and NEW-KEYS, over NEW-KEYS.
Each slot of the result holds the index in OLD-KEYS of its key\\='s
partner, or nil.  The partners are a longest common subsequence, so the
alignment keeps the order of both.  The run both share at either end is
paired first, which leaves little or nothing in the middle in the
usual case: an edit or two inside a diff that is otherwise what it was.
BUDGET is a cons whose car is how many table cells the comparison has
left; a middle that needs more is aligned greedily."
  (let* ((n (length old-keys))
         (m (length new-keys))
         (partners (make-vector m nil))
         (front 0)
         (back 0))
    (while (and (< front n) (< front m)
                (equal (aref old-keys front) (aref new-keys front)))
      (aset partners front front)
      (setq front (1+ front)))
    (while (and (< (+ front back) n) (< (+ front back) m)
                (equal (aref old-keys (- n back 1))
                       (aref new-keys (- m back 1))))
      (aset partners (- m back 1) (- n back 1))
      (setq back (1+ back)))
    (let ((rows (- n front back))
          (columns (- m front back)))
      (cond
       ((or (zerop rows) (zerop columns)))
       ((> (* rows columns) (car budget))
        (revu-since--align-greedily old-keys new-keys front rows columns
                                    partners))
       (t
        (setcar budget (- (car budget) (* rows columns)))
        ;; The middle is aligned by the textbook table, filled from the
        ;; end so that the walk which reads it goes forwards.
        (let ((table (make-vector (1+ rows) nil))
              (row 0)
              (column 0))
          (dotimes (index (1+ rows))
            (aset table index (make-vector (1+ columns) 0)))
          (cl-loop
           for i downfrom (1- rows) to 0 do
           (let ((here (aref table i))
                 (below (aref table (1+ i)))
                 (key (aref old-keys (+ front i))))
             (cl-loop
              for j downfrom (1- columns) to 0 do
              (aset here j (if (equal key (aref new-keys (+ front j)))
                               (1+ (aref below (1+ j)))
                             (max (aref below j) (aref here (1+ j))))))))
          (while (and (< row rows) (< column columns))
            (cond ((equal (aref old-keys (+ front row))
                          (aref new-keys (+ front column)))
                   (aset partners (+ front column) (+ front row))
                   (setq row (1+ row) column (1+ column)))
                  ((>= (aref (aref table (1+ row)) column)
                       (aref (aref table row) (1+ column)))
                   (setq row (1+ row)))
                  (t (setq column (1+ column)))))))))
    partners))

(defun revu-since--source (old file origin claimed)
  "Return the file of OLD that FILE\\='s lines of ORIGIN align with, or nil.
A removed line was in the file under its old path, and an added line is
in the file under its path, so a rename staged or unstaged since the
Hand-off still finds what it was.  Removed lines look first for the old
file with FILE\\='s old path as its own old path, then with FILE\\='s path as
its path; added lines first for FILE\\='s path, then for its old path.  A
file of OLD gives its lines of one Origin to one file only: CLAIMED
holds the (FILE . ORIGIN) pairs already given."
  (let ((path (revu-diff-file-path file))
        (old-path (revu-diff-file-old-path file))
        (free (lambda (candidate)
                (not (gethash (cons candidate origin) claimed)))))
    (when-let* ((found
                 (seq-some
                  (lambda (test)
                    (seq-find (lambda (candidate)
                                (and (funcall free candidate)
                                     (funcall test candidate)))
                              old))
                  (if (equal origin "removed")
                      (list (lambda (candidate)
                              (equal (revu-diff-file-old-path candidate)
                                     old-path))
                            (lambda (candidate)
                              (equal (revu-diff-file-path candidate) path)))
                    (list (lambda (candidate)
                            (equal (revu-diff-file-path candidate) path))
                          (lambda (candidate)
                            (equal (revu-diff-file-path candidate)
                                   old-path)))))))
      (puthash (cons found origin) t claimed)
      found)))

(defun revu-since--held (file state)
  "Return (HELD . KEPT) for FILE of the diff at the Hand-off, cached in STATE.
HELD counts the changed lines of each of FILE\\='s hunks, and KEPT how
many of them have found a partner so far."
  (or (gethash file state)
      (let ((held (make-vector (length (revu-diff-file-hunks file)) 0)))
        (seq-do-indexed
         (lambda (hunk index)
           (aset held index
                 (seq-count (lambda (line)
                              (member (car line) '("added" "removed")))
                            (revu-diff-hunk-lines hunk))))
         (revu-diff-file-hunks file))
        (puthash file (cons held (make-vector (length held) 0)) state))))

(defun revu-since--compare-file (since old file claimed state budget)
  "Record on SINCE the lines of FILE that OLD, the diff at the Hand-off, lacks.
Return a tally for each hunk of FILE: how many of its changed lines have
a partner, how many have none, and the old hunks, as (FILE . INDEX), its
partners are in.  CLAIMED, STATE and BUDGET are the comparison\\='s, as
`revu-since--source', `revu-since--held' and `revu-since--align' read
them."
  (let ((path (revu-diff-file-path file))
        (tallies (make-vector (length (revu-diff-file-hunks file)) nil)))
    (dotimes (index (length tallies))
      (aset tallies index (list 0 0 nil)))
    (dolist (origin '("removed" "added"))
      (let* ((source (revu-since--source old file origin claimed))
             (old-lines (vconcat (and source (revu-since--changed-lines
                                              source origin))))
             (new-lines (vconcat (revu-since--changed-lines file origin)))
             (partners (revu-since--align (vconcat (mapcar #'car old-lines))
                                          (vconcat (mapcar #'car new-lines))
                                          budget))
             (kept (and source (cdr (revu-since--held source state)))))
        (dotimes (index (length new-lines))
          (let* ((entry (aref new-lines index))
                 (tally (aref tallies (nth 1 entry)))
                 (partner (aref partners index)))
            (if partner
                (let ((old-hunk (nth 1 (aref old-lines partner))))
                  (aset kept old-hunk (1+ (aref kept old-hunk)))
                  (setf (nth 0 tally) (1+ (nth 0 tally)))
                  (cl-pushnew (cons source old-hunk) (nth 2 tally)
                              :test #'equal))
              (let ((line (nth 2 entry)))
                (puthash (list path (nth 0 line) (nth 1 line)) t
                         (revu-since-lines since)))
              (setf (nth 1 tally) (1+ (nth 1 tally))))))))
    tallies))

(defun revu-since--same-file-p (old file)
  "Return non-nil when OLD, a parsed diff, has FILE the same.
FILE has no hunks, so nothing in it can be aligned: OLD has it the same
when one of its files has the same path, old path and status, and no
hunks either."
  (seq-find (lambda (candidate)
              (and (null (revu-diff-file-hunks candidate))
                   (equal (revu-diff-file-path candidate)
                          (revu-diff-file-path file))
                   (equal (revu-diff-file-old-path candidate)
                          (revu-diff-file-old-path file))
                   (equal (revu-diff-file-status candidate)
                          (revu-diff-file-status file))))
            old))

(defun revu-since-compare (old new)
  "Return what the parsed diff NEW has that the parsed diff OLD did not.
OLD is the diff saved at the Hand-off and NEW the one on screen, both
lists of `revu-diff-file'.  The result is a `revu-since'."
  (let ((since (revu-since--create
                :lines (make-hash-table :test #'equal)
                :hunks (make-hash-table :test #'equal)
                :counts-by-path (make-hash-table :test #'equal)
                :files (make-hash-table :test #'equal)))
        (claimed (make-hash-table :test #'equal))
        (state (make-hash-table :test #'eq))
        (budget (list revu-since-table-limit))
        (compared nil))
    (dolist (file new)
      (unless (or (revu-diff-file-hunks file)
                  (revu-since--same-file-p old file))
        (puthash (revu-diff-file-path file) t (revu-since-files since)))
      (push (cons file (revu-since--compare-file since old file claimed state
                                                 budget))
            compared))
    ;; A hunk's state waits for every file to be aligned: an old hunk
    ;; may lend its lines to two files, and whether it lost any is known
    ;; only then.
    (pcase-dolist (`(,file . ,tallies) (nreverse compared))
      (seq-do-indexed
       (lambda (hunk index)
         (pcase-let* ((`(,partnered ,lone ,old-hunks) (aref tallies index))
                      (state-now
                       (cond ((zerop (+ partnered lone)) nil)
                             ((zerop partnered) 'new)
                             ((> lone 0) 'changed)
                             ((seq-some
                               (lambda (old-hunk)
                                 (let ((counts (gethash (car old-hunk) state)))
                                   (< (aref (cdr counts) (cdr old-hunk))
                                      (aref (car counts) (cdr old-hunk)))))
                               old-hunks)
                              'changed))))
           (when state-now
             (puthash (cons (revu-diff-file-path file)
                            (revu-diff-hunk-header hunk))
                      state-now (revu-since-hunks since))
             (revu-since--count since (revu-diff-file-path file) state-now))))
       (revu-diff-file-hunks file)))
    (dolist (old-file old)
      (pcase-let ((`(,held . ,kept) (revu-since--held old-file state)))
        (dotimes (index (length held))
          (when (and (> (aref held index) 0) (zerop (aref kept index)))
            (revu-since--count since (revu-diff-file-path old-file) 'gone)))))
    since))

(defun revu-since-line-new-p (since path number origin)
  "Return non-nil when SINCE has the line NUMBER of ORIGIN in PATH as new.
PATH is the path of the file the line is drawn under."
  (and since (gethash (list path origin number) (revu-since-lines since))))

(defun revu-since-hunk-state (since value)
  "Return the state SINCE gives the hunk whose section value is VALUE.
It is `new', `changed', or nil for a hunk that is unchanged."
  (and since (gethash value (revu-since-hunks since))))

(defun revu-since-kept-p (since value)
  "Return non-nil when the section whose value is VALUE is kept by SINCE.
A hunk is kept when it is new or changed since the Hand-off.  A file is
kept when one of its hunks is, or when it has no hunks and the diff at
the Hand-off does not have it the same."
  (if (consp value)
      (revu-since-hunk-state since value)
    (or (gethash value (revu-since-files since))
        (when-let* ((counts (gethash value (revu-since-counts-by-path since))))
          (> (+ (nth 0 counts) (nth 1 counts)) 0)))))

(defun revu-since-unchanged-p (since &optional leaving-out)
  "Return non-nil when SINCE has nothing changed since the Hand-off.
No hunk is changed, new or gone, and no file without hunks differs.  The
paths LEAVING-OUT names are not looked at."
  (and (equal (revu-since-counts since leaving-out) '(0 0 0))
       (not (cl-loop for path being the hash-keys of (revu-since-files since)
                     thereis (not (member path leaving-out))))))

(defun revu-since-counts (since &optional leaving-out)
  "Return (CHANGED NEW GONE), the hunks SINCE counts in each state.
The hunks of the paths LEAVING-OUT names are not counted."
  (let ((total (list 0 0 0)))
    (maphash (lambda (path counts)
               (unless (member path leaving-out)
                 (setq total (cl-mapcar #'+ total counts))))
             (revu-since-counts-by-path since))
    total))

(defun revu-since-read (file)
  "Return the diff saved at FILE, parsed, or a symbol saying why not.
It is `missing' when there is no file, and `unreadable' when it cannot
be read or holds text that is not a diff.  An empty file is the diff of
nothing, which is a diff all the same."
  (cond
   ((not (file-exists-p file)) 'missing)
   (t (condition-case nil
          (let ((text (with-temp-buffer
                        (set-buffer-multibyte nil)
                        (insert-file-contents-literally file)
                        (decode-coding-string (buffer-string) 'utf-8))))
            (or (revu-diff-parse text)
                (if (string-empty-p text) nil 'unreadable)))
        (file-error 'unreadable)))))

;;;; Showing only what changed

(defvar-local revu-since-changed-only nil
  "Non-nil while the buffer shows only what changed since the Hand-off.")

(defun revu-since-keep-p (since keep-p)
  "Return KEEP-P, leaving out as well what SINCE has unchanged.
A section stays when `revu-since-kept-p' keeps it or an unsettled
Annotation is on it, and KEEP-P keeps it too.  KEEP-P is the predicate
`revu-render-diff' reads, or nil for the whole Source.  It comes back
as it was while the current buffer\\='s filter is off, or when SINCE
is nil because there is no Hand-off to compare with."
  (if (not (and revu-since-changed-only since))
      keep-p
    (lambda (value placements)
      (and (or (revu-since-kept-p since value)
               (seq-some (lambda (placement)
                           (not (revu-annotation-settled
                                 (revu-render-placement-annotation placement))))
                         placements))
           (or (null keep-p) (funcall keep-p value placements))))))

;;;###autoload
(defun revu-since-toggle ()
  "Show only what changed since the Hand-off, or everything again.
A hunk that holds an unsettled Annotation stays, and a file with
nothing left to show is hidden whole.  With no Hand-off to compare with,
as before the first one or in a patch or plain-file Review, say so and
change nothing.  When nothing changed since the Hand-off, the filter
goes on and says so."
  (interactive)
  (cond
   (revu-since-changed-only
    (setq revu-since-changed-only nil)
    (revu-render)
    (message "Hunks unchanged since the Hand-off are shown"))
   ((null revu--since)
    (message "There is no Hand-off to compare with"))
   (t
    (setq revu-since-changed-only t)
    (revu-render)
    (if (revu-since-unchanged-p revu--since
                                (revu-ignore-hidden-paths
                                 (revu-review-source (revu-review))
                                 default-directory))
        (message "Nothing has changed since the Hand-off")
      (message "Hunks unchanged since the Hand-off are hidden")))))

(provide 'revu-since)
;;; revu-since.el ends here
