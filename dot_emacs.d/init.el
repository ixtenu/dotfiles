;;; init.el --- GNU Emacs initialization  -*- lexical-binding: t; -*-

;;; Code:

(let ((minver "29"))
  (if (version< emacs-version minver)
      (error "GNU Emacs v%s or later required for this init.el" minver)))

;; Disable garbage collection during initialization for faster startup.
(defvar my-default-gc-cons-threshold gc-cons-threshold
  "Default value of `gc-cons-threshold'.")
(setq gc-cons-threshold most-positive-fixnum)
(defun my-restore-gc-cons-threshold ()
  "Restore `gc-cons-threshold' after init."
  (setq gc-cons-threshold my-default-gc-cons-threshold))
(add-hook 'emacs-startup-hook #'my-restore-gc-cons-threshold)

;;;; Utilities:

(defun my-emacs-d-path (file)
  "Return a path to FILE within the GNU Emacs directory."
  (expand-file-name file user-emacs-directory))

;;;; Package Manager:

;; Bootstrap straight.el.
(defvar bootstrap-version)
(let ((bootstrap-file
       (my-emacs-d-path "straight/repos/straight.el/bootstrap.el"))
      (bootstrap-version 7))
  (unless (file-exists-p bootstrap-file)
    (with-current-buffer
        (url-retrieve-synchronously
         "https://raw.githubusercontent.com/radian-software/straight.el/develop/install.el"
         'silent 'inhibit-cookies)
      (goto-char (point-max))
      (eval-print-last-sexp)))
  (load bootstrap-file nil 'nomessage))

;; Use `use-package' to install packages.
(setq straight-use-package-by-default t)
(straight-use-package 'use-package)

;;;; Operating Systems:

(defconst *is-bsd* (eq system-type 'berkeley-unix))
(defconst *is-linux* (eq system-type 'gnu/linux))
(defconst *is-macos* (eq system-type 'darwin))
(defconst *is-windows* (eq system-type 'windows-nt))
(defconst *is-unix* (or *is-bsd* *is-linux* *is-macos*))

(when (or *is-bsd* *is-linux*)
  ;; I always use window managers where focus follows the mouse.
  (setq focus-follows-mouse t))

(when *is-macos*
  ;; Fix problem where `exec-path' doesn't include the Homebrew path.
  (use-package exec-path-from-shell
    :config
    (exec-path-from-shell-initialize)))

;;;; General Settings:

;; Run Emacs as a server so that emacsclient will work.
(require 'server)
(unless (server-running-p) (server-start))

(global-auto-revert-mode 1) ; Revert externally edited files.

;; Live dangerously.
(setq create-lockfiles nil)
(setq make-backup-files nil)

(save-place-mode 1) ; Remember position in files.
(recentf-mode 1) ; Remember recently edited files.
(setq recentf-max-menu-items 32) ; Default is 10.
(global-set-key (kbd "C-c R") 'recentf-open-files)

;; Reduce buffer list clutter from dired.
(setq dired-kill-when-opening-new-dired-buffer t)

;; Always kill the current buffer instead of prompting.
(global-set-key (kbd "C-x k") 'kill-current-buffer)

(delete-selection-mode 1) ; Typing replaces selection.

(setq large-file-warning-threshold nil) ; Open big files without prompting.

;; Disable garbage collection when minibuffer is active.
;; https://bling.github.io/blog/2016/01/18/why-are-you-changing-gc-cons-threshold/
(defun my-gc-minibuffer-setup-hook ()
  (setq gc-cons-threshold most-positive-fixnum))
(defun my-gc-minibuffer-exit-hook ()
  (setq gc-cons-threshold my-default-gc-cons-threshold))
(add-hook 'minibuffer-setup-hook #'my-gc-minibuffer-setup-hook)
(add-hook 'minibuffer-exit-hook #'my-gc-minibuffer-exit-hook)

;; Make it easier to restart Emacs.
(use-package restart-emacs
  :commands restart-emacs)

;; Tell EasyPG to prompt for password with Emacs.  This is reverted once a GUI
;; frame is opened (see `my-setup-gui-frame').
(setq epg-pinentry-mode 'loopback)

(defun my-add-to-path (newpath)
  "Add NEWPATH to `exec-path' and the PATH environment variable, if it
exists and is not already present."
  (when (file-directory-p newpath)
    (let* ((path (or (getenv "PATH") ""))
           (entries (split-string path path-separator t)))
      (unless (member newpath entries)
        (setenv "PATH" (if (string-empty-p path)
                           newpath
                         (concat path path-separator newpath)))))
    ;; `add-to-list' dedupes by `equal', matching the member-check above.
    (add-to-list 'exec-path newpath)))

(my-add-to-path (concat (getenv "HOME") "/bin"))
(my-add-to-path (concat (getenv "HOME") "/.local/bin"))
(my-add-to-path (concat (getenv "HOME") "/go/bin"))
(my-add-to-path (concat (getenv "HOME") "/.cargo/bin"))

;; native-compilation causes warnings with some packages: by default, this opens
;; the *Warnings* window, which is annoying, so suppress it.
(setq native-comp-async-report-warnings-errors nil)

;; Enable mouse support in terminal frames.  This is a no-op in a GUI frame, so
;; it's safe to set unconditionally.
(xterm-mouse-mode 1)

;; Open a URL in a web browser
(global-set-key (kbd "C-c u") #'browse-url)

;; Prefer vertical window splitting.
(setq split-height-threshold nil)

;; *scratch* starts out empty.
(setq initial-scratch-message nil)

(setq mouse-autoselect-window t) ; window focus follows mouse

(setq view-read-only t) ; auto-enable view mode in read-only buffers

;;;; Appearance (UI Elements):

(setq inhibit-startup-screen t)

;; These are undefined in builds without GUI support (e.g., Nixpkgs `emacs-nox').
(when (fboundp 'tool-bar-mode)
  (tool-bar-mode 0))
(when (fboundp 'scroll-bar-mode)
  (scroll-bar-mode 0))

;; Disable the menu bar by default but make it easy to enable.
(menu-bar-mode 0)
(global-set-key (kbd "C-c m") #'menu-bar-mode)

(column-number-mode 1)

(show-paren-mode 1)
(setq show-paren-delay 0)

(blink-cursor-mode 0)
;; Switch to an underbar cursor while in overwrite mode.
(defun my-overwrite-mode-hook ()
  "Switch the cursor between a box and an underbar based on overwrite mode."
  (setq cursor-type (if overwrite-mode 'hbar 'box)))
(add-hook 'overwrite-mode-hook #'my-overwrite-mode-hook)

;; Search shows current match # and total match # in the mode-line
(use-package anzu
  :config
  (global-anzu-mode +1))

;;;; Appearance (Theme, Style, etc.):

(setq custom-safe-themes t)

(straight-use-package
 '(almost-mono-themes :type git :host github :repo "ixtenu/almost-mono-themes"))
(load-theme 'almost-mono-black t)

(defvar my-preferred-gui-font
  "Cascadia Code 12"
  ;; "Iosevka 14"
  ;; "Fixedsys Excelsior 3.01 12"
  "Preferred font for GUI frames.")

(defvar my-gui-once-done nil
  "Non-nil after one-time GUI-only setup has run.")
(defun my-setup-gui-frame (frame)
  "Apply GUI-only configuration when FRAME is graphical."
  (when (display-graphic-p frame)
    (with-selected-frame frame
      ;; Make the mouse pointer visible atop the nearly black background.
      (set-mouse-color "white")
      ;; Ignore errors in case the configured font is not (yet) installed.
      (ignore-errors
        (set-frame-font my-preferred-gui-font t t)))
    (unless my-gui-once-done
      (setq my-gui-once-done t)
      ;; Clock in modeline.  Only done for GUI frames (terminal modelines are
      ;; space-constrained).
      (setq display-time-format "%H:%M"
            display-time-default-load-average nil)
      (display-time-mode 1)
      ;; The first GUI frame will install nerd-icons fonts if they are not
      ;; already present.  Deferred until here because `find-font' needs a
      ;; graphical font backend to give meaningful answers.
      (when (and (fboundp 'nerd-icons-install-fonts)
                 (not (find-font (font-spec :name "Symbols Nerd Font Mono"))))
        (nerd-icons-install-fonts t))
      ;; Once a GUI frame is opened, allow PIN entry via GUI popup.
      (setq epg-pinentry-mode nil))))

;; GUI-only frame setup.  Routed through `after-make-frame-functions' so
;; emacsclient frames created under --daemon receive the same treatment as a
;; non-daemon initial frame (where `display-graphic-p' is t at init).
(add-hook 'after-make-frame-functions #'my-setup-gui-frame)
;; Apply to the initial frame for the non-daemon case.  Do this after startup is
;; complete, after nerd-icons has been loaded.
(defun my-setup-gui-frame-hook ()
  (my-setup-gui-frame (selected-frame)))
(add-hook 'emacs-startup-hook #'my-setup-gui-frame-hook())

(use-package ligature
  :config
  (ligature-set-ligatures
   'prog-mode
   '("!=" "->" "<=" ">=" "<<" ">>" "<<=" ">>=" "||" "&&" "!!"))
  (global-ligature-mode t))

;; nerd-icons is required by doom-modeline and nerd-icons-dired.
;; Fonts auto-install on first GUI frame; see `my-setup-gui-frame'.
(use-package nerd-icons
  :defer t)

;; Dired eye candy.
(use-package nerd-icons-dired
  :commands nerd-icons-dired-mode)
(defun my-dired-mode-hook ()
  "Enable nerd-icons in dired buffers shown in graphical frames."
  (when (display-graphic-p)
    (nerd-icons-dired-mode 1)))
(add-hook 'dired-mode-hook #'my-dired-mode-hook)

;; Modeline eye candy.
(use-package doom-modeline
  :init (doom-modeline-mode 1)
  ;; Fix issue with "../../.." (etc.) shown in modeline for paths visited via
  ;; symlink.  See the doom-modeline README for details.
  :config (setq doom-modeline-project-detection 'project))

(setq frame-resize-pixelwise t) ; No gaps around "maximized" window.

;; Distraction-free writing.
(use-package olivetti
  :bind ("C-c z" . olivetti-mode))

(defun my-olivetti-focus ()
  "Close other windows, fullscreen the frame, and toggle `olivetti-mode'."
  (interactive)
  (delete-other-windows)
  (toggle-frame-fullscreen)
  (olivetti-mode 'toggle))
(global-set-key (kbd "S-<f11>") #'my-olivetti-focus)

;;;; Project Management:

;;; For projectile-ripgrep.
(when (executable-find "rg")
  (use-package rg
    :init (rg-enable-default-bindings)))

(use-package projectile
  :init
  (projectile-mode 1)
  :bind (:map projectile-mode-map ("C-c p" . projectile-command-map)))

;;;; Input:

(global-set-key (kbd "C-x C-m") 'execute-extended-command)
(setq use-short-answers t)

;; Display possible completions for partial keychords.
(use-package which-key
  :config (which-key-mode 1))

;; Change the behavior of C-x 1: after using C-x 1 to hide the other windows,
;; use C-x 1 again to unhide them.
(use-package zygospore
  :bind (("C-x 1" . zygospore-toggle-delete-other-windows)))

;; Transient menus.  Useful for packages which expose a large command family:
;; the whole family hangs off a single key instead of consuming one `C-c
;; <letter>' binding each.  Loaded eagerly because `defhydra' is a macro, so it
;; must be available when the menu definitions below are evaluated.
(use-package hydra)

;;;; Navigation:

;; Easier window navigation
(use-package ace-window
  :bind (("M-o" . ace-window)))
(global-set-key (kbd "C-c <left>") 'windmove-left)
(global-set-key (kbd "C-c <right>") 'windmove-right)
(global-set-key (kbd "C-c <up>") 'windmove-up)
(global-set-key (kbd "C-c <down>") 'windmove-down)

;; Scroll the view by a single line without moving point (unless point would
;; go offscreen).  Mode keymaps take precedence.
(global-set-key (kbd "M-n") #'scroll-up-line)
(global-set-key (kbd "M-<down>") #'scroll-up-line)
(global-set-key (kbd "M-p") #'scroll-down-line)
(global-set-key (kbd "M-<up>") #'scroll-down-line)

;; Jump to things
(use-package avy
  :bind (("C-:"   . avy-goto-char)
         ("C-'"   . avy-goto-char-2)
         ("M-g f" . avy-goto-line)))

(use-package goto-line-preview
  :bind (([remap goto-line] . goto-line-preview)))

;;;; Completion:

(use-package vertico
  :init
  (vertico-mode))

;; Persist history over Emacs restarts.  Vertico sorts by history position.
(use-package savehist
  :init
  (savehist-mode))

(use-package emacs
  :custom
  ;; Enable context menu.  `vertico-multiform-mode' adds a menu in the
  ;; minibuffer to switch display modes.
  (context-menu-mode t)
  ;; Support opening new minibuffers from inside existing minibuffers.
  (enable-recursive-minibuffers t)
  ;; Hide commands in M-x which do not work in the current mode.  Vertico
  ;; commands are hidden in normal buffers.  This setting is useful beyond
  ;; Vertico.
  (read-extended-command-predicate #'command-completion-default-include-p)
  ;; Do not allow the cursor in the minibuffer prompt.
  (minibuffer-prompt-properties
   '(read-only t cursor-intangible t face minibuffer-prompt)))

(use-package orderless
  :custom
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles partial-completion))))
  (completion-category-defaults nil) ; Disable defaults, use our settings
  (completion-pcm-leading-wildcard t))

;;;; User Utilities:

(use-package crux
  :bind
  (("C-x 4 t" . #'crux-transpose-windows) ; Swap buffers in current/other window
   ("C-c o" . #'crux-open-with) ; Open visited file with default application
   ("C-c D" . #'crux-delete-file-and-buffer) ; Delete visited file and its buffer
   ("C-c r" . #'crux-rename-file-and-buffer) ; Rename visited file and its buffer
   ("C-c c" . #'crux-copy-file-preserve-attributes) ; cp -a
   ("C-c !" . #'crux-sudo-edit) ; Edit visited file with sudo
   ("C-c I" . #'crux-find-user-init-file) ; Open init.el
   ("C-c P" . #'crux-kill-buffer-truename) ; Copy path to visited file
   ("C-c k" . #'crux-kill-other-buffers) ; Kill all buffers except current
   ("C-c d" . #'crux-duplicate-current-line-or-region)))

(defun my-close-all-buffers ()
  "Close all buffers."
  (interactive)
  (mapc 'kill-buffer (buffer-list)))
(global-set-key (kbd "C-c W") #'my-close-all-buffers)

;; Copied from https://stackoverflow.com/a/207067
;; (c) Greg Mattes, CC BY-SA 4.0
(defun my-generalized-shell-command (command arg)
  "Unifies `shell-command' and `shell-command-on-region'.  If no region is
selected, run a shell command just like M-x shell-command (M-!).  If no
region is selected and an argument is a passed, run a shell command and
place its output after the mark as in C-u M-x `shell-command' (C-u M-!).
If a region is selected pass the text of that region to the shell and
replace the text in that region with the output of the shell command as
in C-u M-x `shell-command-on-region' (C-u M-|).  If a region is selected
AND an argument is passed (via C-u) send output to another buffer
instead of replacing the text in region."
  (interactive (list (read-from-minibuffer "Shell command: " nil nil nil 'shell-command-history)
                     current-prefix-arg))
  (let ((p (if mark-active (region-beginning) 0))
        (m (if mark-active (region-end) 0)))
    (if (= p m)
        ;; No active region
        (if (eq arg nil)
            (shell-command command)
          (shell-command command t))
      ;; Active region
      (if (eq arg nil)
          (shell-command-on-region p m command t t)
        (shell-command-on-region p m command)))))

(global-set-key (kbd "C-c \\") #'my-generalized-shell-command)
(global-set-key (kbd "C-|") #'my-generalized-shell-command)

;; Terminal emulator powered by libghostty.  `C-c t' visits the terminal,
;; creating it if needed; with a prefix argument it creates another one.
(use-package ghostel
  ;; On NixOS, Emacs comes with ghostel (emacsPackages.ghostel), so tell
  ;; straight it is built in; elsewhere, straight installs it from MELPA.
  :straight `(ghostel :type ,(if (locate-library "ghostel") 'built-in 'git))
  :bind ("C-c t" . ghostel))

;;;; Git:

(use-package git-modes)

(use-package magit
  :bind
  ("C-c g" . 'magit-file-dispatch))

(defun my-git-commit-mode-hook ()
  "Wrap Git commit messages at 72 columns."
  (setq fill-column 72)
  (turn-on-auto-fill))
(add-hook 'git-commit-mode-hook #'my-git-commit-mode-hook)

(use-package git-timemachine
  :commands git-timemachine)

;;;; Text Editing:

(set-language-environment "UTF-8")
(set-default-coding-systems 'utf-8-unix)
(prefer-coding-system 'utf-8)

(setq-default indent-tabs-mode nil)
(setq-default tab-width 2)

(setq-default require-final-newline t)
(setq-default fill-column 80)
;; Virtual indentation/prefixes for wrapped lines.
(use-package adaptive-wrap
  :commands adaptive-wrap-prefix-mode)
(defun my-text-mode-hook ()
  "Enable wrapping behavior in text buffers."
  (auto-fill-mode 1)
  (visual-line-mode 1)
  (adaptive-wrap-prefix-mode 1))
(add-hook 'text-mode-hook #'my-text-mode-hook)

(global-set-key (kbd "C-c q") 'auto-fill-mode)
(global-set-key (kbd "C-c Q") 'refill-mode)

(defun my-french-spacing-toggle ()
  "Toggle `sentence-end-double-space' between t and nil."
  (interactive)
  (setq sentence-end-double-space (not sentence-end-double-space)))
(global-set-key (kbd "C-c C-.") 'my-french-spacing-toggle)

(setq kill-whole-line t)
(setq backward-delete-char-untabify-method 'hungry)

;; Cleanup whitespace only on edited lines.
(use-package ws-butler
  :hook ((prog-mode . ws-butler-mode)
         (text-mode . ws-butler-mode))
  :config
  ;; Fix indentation to be consistent with `indent-tabs-mode'.
  (setq ws-butler-convert-leading-tabs-or-spaces t))

(global-set-key (kbd "C-c w") 'whitespace-mode)

(when-let* ((aspell (executable-find "aspell")))
  (setq ispell-program-name aspell))
(defun my-flyspell-toggle ()
  "Toggle flyspell-mode and run flyspell-buffer when enabling it."
  (interactive)
  (if flyspell-mode
      (flyspell-mode 0)
    (if (derived-mode-p 'prog-mode)
        (flyspell-prog-mode)
      (flyspell-mode 1))
    (flyspell-buffer)))
(global-set-key (kbd "<f6>") #'my-flyspell-toggle)

(global-set-key (kbd "M-u") 'upcase-dwim)
(global-set-key (kbd "M-l") 'downcase-dwim)
(global-set-key (kbd "M-c") 'capitalize-dwim)

;; my-open-line functions from: https://stackoverflow.com/a/2173393
;; (c) seh, CC BY-SA 4.0

;; like vi's "O" command
(defun my-open-line-above ()
  "Insert a newline above the current line and put point at beginning."
  (interactive)
  (unless (bolp)
    (beginning-of-line))
  (newline)
  (forward-line -1)
  (indent-according-to-mode))

;; like vi's "o" command
(defun my-open-line-below ()
  "Insert a newline below the current line and put point at beginning."
  (interactive)
  (unless (eolp)
    (end-of-line))
  (newline-and-indent))

(defun my-open-line (&optional abovep)
  "Insert a newline below the current line and put point at beginning.
With a prefix argument, insert a newline above the current line."
  (interactive "P")
  (if abovep
      (my-open-line-above)
    (my-open-line-below)))

(global-set-key (kbd "C-<return>") #'my-open-line)
(global-set-key (kbd "S-<return>") #'my-open-line-above)

;;;; Text Editing (Knuth-Plass fill-paragraph):

;; Optimal (non-greedy) paragraph filler bound to M-j.
;;
;; `my-fill-paragraph-kp' runs the stock `fill-paragraph', so the major mode's
;; own filling code still decides what the paragraph is and what its fill
;; prefix is (comments, Markdown block quotes and lists, code blocks, etc.).
;; While it runs, `fill-region-as-paragraph' -- the function every fill path
;; ends up calling to break lines -- is replaced by
;; `my-kp-fill-region-as-paragraph', which picks the line breaks with the
;; Knuth-Plass DP algorithm: cost of a non-final line with s spare columns is
;; s².  The last line is never penalised.
;;
;; On top of what the major mode knows, list items (`-', `+', `*', `1.',
;; `1)', `#.'), optionally after a comment or `>' prefix, always start a new
;; paragraph and get continuation lines aligned with the item text; a `>'
;; quotation keeps its `>' on every line; and extra indentation after a
;; comment prefix (e.g. `//   text') is kept on every line.
;;
;; Wide characters (e.g., CJK) count as 2 columns via `string-width'.
;; Respects `sentence-end-double-space'.

(require 'cl-lib)

(defconst my-kp-abbreviations
  '("Mr." "Ms." "Mrs." "Dr." "Prof." "St." "vs." "approx."
    "fig." "Fig." "vol." "Vol." "e.g." "i.e." "viz.")
  "English abbreviations ending with `.' that do not end a sentence.")

(defconst my-kp-list-marker-regexp
  "\\(?:[-+*•]\\|[0-9]\\{1,9\\}[.)]\\|#\\.\\)[ \t]+"
  "Regexp matching a list item marker and the whitespace after it.")

(defconst my-kp-line-prefix-regexp
  "\\(?://+!?\\|#+\\|;+\\|--+\\|%+\\|\\*+\\|>\\)"
  "Regexp matching a comment or quotation token that may precede a list marker.")

(defvar my-kp--user-fill-prefix nil
  "The `fill-prefix' in effect when `my-fill-paragraph-kp' was invoked.
When non-empty, the user set it explicitly, and it is used as-is.")

(defun my-kp-sentence-end-p (word)
  "Return non-nil if WORD ends a sentence.
Strips trailing `\"', `'', `)', and `]' to find the base word, then
returns nil if the base is in `my-kp-abbreviations', and otherwise
returns non-nil when the base ends with `.', `?', or `!'."
  (let ((i (1- (length word))))
    (while (and (>= i 0) (memq (aref word i) '(?\" ?' ?\) ?\])))
      (setq i (1- i)))
    (when (>= i 0)
      (let ((base (substring word 0 (1+ i))))
        (and (memq (aref base (1- (length base))) '(?. ?? ?!))
             (not (member base my-kp-abbreviations)))))))

(defun my-kp-compute-gaps (words)
  "Return a vector of inter-word gap widths for WORDS.
Each gap is 1, except that when `sentence-end-double-space' is non-nil
a gap following a sentence-ending word (see `my-kp-sentence-end-p') is 2.
The vector has length (max 0 (1- (length WORDS)))."
  (let* ((n  (length words))
         (gv (make-vector (max 0 (1- n)) 1)))
    (when sentence-end-double-space
      (let ((wv (vconcat words))
            (i  0))
        (while (< i (1- n))
          (when (my-kp-sentence-end-p (aref wv i))
            (aset gv i 2))
          (setq i (1+ i)))))
    gv))

(defun my-kp-compute-breaks (widths gaps first-width rest-width)
  "Return optimal line-break positions for boxes of WIDTHS columns.
WIDTHS is a vector of per-box column counts.  GAPS is a vector of
inter-box spacings (GAPS[k] separates box k from box k+1).  The first
line may hold FIRST-WIDTH columns and every later line REST-WIDTH.
Non-final lines are penalised by the square of their slack; the final
line incurs no penalty.  A box wider than its line is forced onto a line
of its own without penalty.  Returns a sorted list of 0-indexed box
positions where new lines begin (the break before box 0 is implicit)."
  (let* ((n    (length widths))
         (dp   (make-vector (1+ n) most-positive-fixnum))
         (prev (make-vector (1+ n) 0)))
    (aset dp 0 0)
    (let ((i 0))
      (while (< i n)
        (when (< (aref dp i) most-positive-fixnum)
          (let ((max-width (if (= i 0) first-width rest-width))
                (j i) (w 0) (stop nil))
            (while (and (< j n) (not stop))
              ;; Accumulate width: box widths + inter-box gaps.
              ;; gaps[j-1] is the space between box j-1 and box j.
              (setq w (if (= j i)
                          (aref widths j)
                        (+ w (aref gaps (1- j)) (aref widths j))))
              (cond
               ;; Boxes i..j fit on one line.
               ((<= w max-width)
                (let* ((slack   (- max-width w))
                       (penalty (if (= j (1- n)) 0 (* slack slack)))
                       (cost    (+ (aref dp i) penalty)))
                  (when (< cost (aref dp (1+ j)))
                    (aset dp (1+ j) cost)
                    (aset prev (1+ j) i)))
                (setq j (1+ j)))
               ;; Single box wider than the line: force it alone.
               ((= j i)
                (when (< (aref dp i) (aref dp (1+ j)))
                  (aset dp (1+ j) (aref dp i))
                  (aset prev (1+ j) i))
                (setq stop t))
               ;; Multiple boxes overflow: stop extending this line.
               (t (setq stop t))))))
        (setq i (1+ i))))
    ;; Trace prev[] backwards to reconstruct line-start positions.
    (let (breaks (pos n))
      (while (> pos 0)
        (let ((p (aref prev pos)))
          (when (> p 0) (push p breaks))
          (setq pos p)))
      breaks)))

(defun my-kp--string-column (string column)
  "Return the column reached by inserting STRING at COLUMN.
Accounts for tabs (via `tab-width') and wide characters."
  (dotimes (i (length string))
    (let ((c (aref string i)))
      (setq column (if (eq c ?\t)
                       (* (1+ (/ column tab-width)) tab-width)
                     (+ column (char-width c))))))
  column)

(defun my-kp--paragraph-start ()
  "Return `paragraph-start' extended so that list items start paragraphs.
A list marker may follow comment or `>' prefix tokens.  In `prog-mode' a
bare `*' is a block-comment continuation, so a `*' bullet must follow a
prefix token there."
  (let* ((pfx   (concat "\\(?:" my-kp-line-prefix-regexp "[ \t]+\\)"))
         (num   "[0-9]\\{1,9\\}[.)]\\|#\\.")
         (item  (concat "[ \t]*" pfx "*\\(?:"
                        (if (derived-mode-p 'prog-mode) "[-+•]" "[-+*•]")
                        "\\|" num "\\)[ \t]+\\S-")))
    (concat paragraph-start "\\|" item
            (when (derived-mode-p 'prog-mode)
              (concat "\\|[ \t]*" pfx "+\\*[ \t]+\\S-")))))

(defun my-kp--fill-prefix-regexp (prefix)
  "Return the regexp `fill-delete-prefix' uses to recognise PREFIX."
  (if (and prefix (not (string-match "\\`[ \t]*\\'" prefix)))
      (concat "[ \t]*\\("
              (replace-regexp-in-string "[ \t]+" "[ \t]*" (regexp-quote prefix))
              "\\)?[ \t]*")
    "[ \t]*"))

(defun my-kp--words (beg end)
  "Return a list of (START . END) bounds of the words between BEG and END."
  (save-excursion
    (goto-char beg)
    (let (words)
      (while (progn (skip-chars-forward " \t" end) (< (point) end))
        (let ((s (point)))
          (skip-chars-forward "^ \t" end)
          (push (cons s (point)) words)))
      (nreverse words))))

(defun my-kp-fill-region-as-paragraph (orig from to &optional justify
                                            nosqueeze squeeze-after)
  "Knuth-Plass replacement for `fill-region-as-paragraph'.
ORIG is the original `fill-region-as-paragraph'; FROM, TO, JUSTIFY,
NOSQUEEZE and SQUEEZE-AFTER are as for it.  ORIG is first run with an
unbounded fill column, which joins the paragraph into one line with all
the usual prefix handling and returns the fill prefix; the line is then
re-spaced, broken with `my-kp-compute-breaks', and justified.  Point is
left at the beginning of the line following the paragraph, and the fill
prefix used is returned, just like ORIG."
  (let ((how (save-excursion
               (goto-char (min from to))
               (skip-chars-forward " \t\n" (max from to))
               (and (< (point) (max from to)) ; else no text to fill
                    (let ((j (or justify (current-justification))))
                      (if (eq j t) (current-justification) j))))))
    (if (or nosqueeze (memq how '(nil center right)))
        ;; Not something Knuth-Plass helps with: fill the stock way.
        (funcall orig from to justify nosqueeze squeeze-after)
      (let* ((beg (copy-marker (min from to)))
             (sq  (and squeeze-after (copy-marker squeeze-after)))
             (pfx (let ((fill-column most-positive-fixnum))
                    (funcall orig beg (max from to) 'left nil sq)))
             (adaptive (and adaptive-fill-mode
                            (member my-kp--user-fill-prefix '(nil ""))))
             bol eol ts lead cont)
        ;; Locate the joined line just as ORIG did, and the end of the
        ;; part of it that ORIG treated as the fill prefix.
        (goto-char beg)
        (skip-chars-forward " \t\n")
        (setq bol (line-beginning-position)
              eol (copy-marker (line-end-position)))
        (goto-char (max bol beg))
        (when (looking-at (my-kp--fill-prefix-regexp pfx))
          (goto-char (match-end 0)))
        (setq lead (and adaptive
                        (= (max bol beg) bol)
                        (or (null sq) (<= sq (point)))
                        (buffer-substring-no-properties bol (point))))
        (when (and sq (< (point) sq))
          (goto-char (min sq eol)))
        ;; Work out the prefix for continuation lines.
        (setq cont pfx)
        (when lead
          (let (quoted)
            ;; If ORIG found no textual prefix (as for a one-line paragraph
            ;; whose prefix it couldn't vouch for), look for comment or `>'
            ;; tokens before a list marker, or for a `>' quotation.
            (when (string-match-p "\\`[ \t]*\\'" (or pfx ""))
              (cond
               ((looking-at (concat "\\(\\(?:" my-kp-line-prefix-regexp
                                    "[ \t]+\\)+\\)" my-kp-list-marker-regexp))
                (goto-char (match-end 1)))
               ((looking-at "\\(?:>[ \t]*\\)+")
                (setq quoted t)
                (goto-char (match-end 0)))))
            (cond
             ;; List item: align continuation lines with the item text.
             ((and (looking-at my-kp-list-marker-regexp)
                   (< (match-end 0) eol))
              (let ((lead-col (current-column)))
                (goto-char (match-end 0))
                (setq cont (concat (buffer-substring-no-properties
                                    bol (match-beginning 0))
                                   (make-string (- (current-column) lead-col)
                                                ?\s)))))
             ;; A `>' quotation, or a prefix with extra indentation after
             ;; it: repeat what the first line has.
             ((or quoted
                  (and (string-match-p "[^ \t]" (or pfx ""))
                       (string-match-p "[^ \t]" lead)))
              (setq cont (buffer-substring-no-properties bol (point)))))))
        (setq ts (point))
        (let* ((fill-prefix cont)
               (fc (current-fill-column))
               (first-w (- fc (current-column)))
               ;; Where `fill-newline' will leave continuation lines.
               (rest-w (- fc (cond
                              (cont (my-kp--string-column
                                     cont (current-left-margin)))
                              (fill-indent-according-to-mode
                               (save-excursion (goto-char bol)
                                               (current-indentation)))
                              (t (current-left-margin)))))
               (words (vconcat (my-kp--words ts eol)))
               (gaps (my-kp-compute-gaps
                      (mapcar (lambda (w) (buffer-substring-no-properties
                                           (car w) (cdr w)))
                              words))))
          ;; Re-space the line, working backwards so that earlier word
          ;; positions stay valid.
          (let ((k (1- (length words))))
            (while (> k 0)
              (let ((e (cdr (aref words (1- k))))
                    (s (car (aref words k)))
                    (g (aref gaps (1- k))))
                (unless (equal (buffer-substring-no-properties e s)
                               (make-string g ?\s))
                  (goto-char e)
                  (delete-region e s)
                  (insert-and-inherit (make-string g ?\s))))
              (setq k (1- k))))
          (setq words (my-kp--words ts eol))
          (when words
            ;; Glue words together wherever `fill-nobreak-p' forbids a
            ;; break, giving the boxes that the DP lays out.
            (let (boxes widths bgaps)
              (dolist (w words)
                (if (and boxes
                         (save-excursion (goto-char (car w)) (fill-nobreak-p)))
                    (setcdr (car boxes) (cdr w))
                  (push (cons (car w) (cdr w)) boxes)))
              (setq boxes (nreverse boxes))
              (setq widths (vconcat
                            (mapcar (lambda (b) (string-width
                                                 (buffer-substring-no-properties
                                                  (car b) (cdr b))))
                                    boxes)))
              (setq bgaps (vconcat
                           (cl-loop for (a b) on boxes while b
                                    collect (- (car b) (cdr a)))))
              (let ((breaks (my-kp-compute-breaks
                             widths bgaps (max 1 first-w) (max 1 rest-w)))
                    (starts (vconcat (mapcar #'car boxes))))
                ;; Break the line, again from the end backwards.
                (dolist (b (reverse breaks))
                  (goto-char (aref starts b))
                  (fill-newline)))))
          ;; Justify, as `fill-region-as-paragraph' would.
          (unless (memq how '(left none))
            (goto-char bol)
            (while (< (line-end-position) eol)
              (justify-current-line how nil t)
              (forward-line 1))
            (justify-current-line how t t))
          ;; Leave point after the final newline.
          (goto-char eol)
          (unless (eobp) (forward-char 1))
          (set-marker beg nil)
          (set-marker eol nil)
          (when sq (set-marker sq nil))
          cont)))))

(defun my-fill-paragraph-kp (&optional justify region)
  "Fill the paragraph at point using the Knuth-Plass algorithm.
This is `fill-paragraph' (see there for JUSTIFY and REGION), with the
same paragraph and fill-prefix handling, but instead of breaking lines
greedily it minimises total squared slack across all non-final lines.
The last line is never penalised for being short.

In addition, list items start a paragraph even in modes that don't know
about lists, and their continuation lines are aligned with the item text;
this also works inside comments and `>' quotations.

Wide characters (CJK etc.) count as 2 columns via `string-width'.
Respects `sentence-end-double-space'.

Bound to \\[my-fill-paragraph-kp]."
  (interactive (progn
                 (barf-if-buffer-read-only)
                 (list (and current-prefix-arg 'full) t)))
  (let* ((prog (derived-mode-p 'prog-mode))
         (orig (symbol-function 'fill-region-as-paragraph))
         (my-kp--user-fill-prefix fill-prefix)
         (paragraph-start (my-kp--paragraph-start))
         ;; Some modes (e.g. `go-mode') bind `fill-prefix' to the comment
         ;; prefix, which makes `forward-paragraph' ignore `paragraph-start'
         ;; and hence run list items together.
         (paragraph-ignore-fill-prefix (or prog paragraph-ignore-fill-prefix)))
    ;; In code, `fill-paragraph' would happily merge code lines and the
    ;; comments next to them; like `prog-fill-reindent-defun', only fill
    ;; inside a comment or string.
    (when (and prog
               (not (and region (use-region-p)))
               (not (nth 8 (syntax-ppss)))
               (not (and comment-start-skip
                         (save-excursion
                           (re-search-forward
                            (concat "\\=[ \t]*\\(?:" comment-start-skip "\\)")
                            (line-end-position) t)))))
      (user-error "Not in a comment or string"))
    (cl-letf (((symbol-function 'fill-region-as-paragraph)
               (lambda (from to &optional justify nosqueeze squeeze-after)
                 (my-kp-fill-region-as-paragraph
                  orig from to justify nosqueeze squeeze-after))))
      (fill-paragraph justify region))))

(global-set-key (kbd "M-j") #'my-fill-paragraph-kp)

;;;; Markdown:

(use-package markdown-mode
  :mode "\\.md\\'")

;; Don't use a different font for code.
(with-eval-after-load 'markdown-mode
  (set-face-attribute 'markdown-code-face nil :inherit 'default))

;; Obsidian <https://obsidian.md/> integration.
(use-package obsidian
  :config
  (global-obsidian-mode t)
  :custom
  (obsidian-directory "~/obsidian/main")
  (obsidian-inbox-directory "inbox")
  (obsidian-daily-notes-directory "daily")
  (markdown-enable-wiki-links t)
  :bind (:map obsidian-mode-map
              ("C-c C-n" . obsidian-capture)
              ("C-c C-l" . obsidian-insert-wikilink)
              ("C-c C-o" . obsidian-follow-link-at-point)
              ("C-c C-p" . obsidian-jump)
              ("C-c C-b" . obsidian-backlink-jump)))

;; obsidian.el exposes more commands than are worth spending a `C-c' binding on
;; each, and the bundled `obsidian-hydra' covers only nine of them, so define a
;; fuller menu here.
;;
;; Heads exit the menu by default.  The cache and panel heads are red so they
;; stay open and can be repeated: none of them move point, so there is no buffer
;; switch to swallow the next keystroke.
;;
;; Bound globally rather than in `obsidian-mode-map' because several of these
;; commands (jump, search, capture, daily note, change vault) are worth reaching
;; from a buffer outside the vault.
(defhydra my-obsidian-hydra (:color blue :hint nil)
  "
Obsidian
"
  ("j" obsidian-jump "jump to note" :column "Navigate")
  ("f" obsidian-follow-link-at-point "follow link")
  ("," obsidian-jump-back "jump back")
  ("s" obsidian-search "search text")
  ("t" obsidian-find-tag "search tag")

  ("b" obsidian-backlink-jump "jump to link" :column "Backlinks")
  ("B" obsidian-backlinks-window "visit panel")
  ("p" obsidian-toggle-backlinks-panel "toggle panel" :color red)
  ("P" obsidian-backlinks-set-panel-width "panel width" :color red)

  ("c" obsidian-capture "capture note" :column "Edit")
  ("n" obsidian-daily-note "daily note")
  ("w" obsidian-insert-wikilink "insert wikilink")
  ("l" obsidian-insert-link "insert md link")
  ("#" obsidian-insert-tag "insert tag")
  ("k" obsidian-remove-link "remove link")
  ("m" obsidian-move-file "move/rename")

  ("v" obsidian-change-vault "change vault" :column "Vault")
  ("u" obsidian-update "update cache" :color red)
  ("r" obsidian-rescan-buffer "rescan buffer" :color red)
  ("R" obsidian-rescan-cache "rescan vault" :color red)
  ("a" obsidian-start-update-timer "auto-update on" :color red)
  ("A" obsidian-stop-update-timer "auto-update off" :color red)
  ("q" nil "quit"))

(global-set-key (kbd "C-c n") #'my-obsidian-hydra/body)

;; The Obsidian application soft-wraps notes and never inserts hard line breaks,
;; so for consistency do the same from GNU Emacs: turn `auto-fill-mode' off
;; inside the vault.
;;
;; This relies on hook order: `global-obsidian-mode' enables `obsidian-mode' via
;; `after-change-major-mode-hook', which `run-mode-hooks' runs after the major
;; mode's own hooks.  So this fires after `my-text-mode-hook' has enabled
;; `auto-fill-mode' and wins.
(defun my-obsidian-mode-hook ()
  "Disable `auto-fill-mode' in Obsidian notes.
Guarded on `obsidian-mode' because minor mode hooks also run on exit."
  (when obsidian-mode
    (auto-fill-mode 0)))
(add-hook 'obsidian-mode-hook #'my-obsidian-mode-hook)

;;;; Org:

(defun my-org-mode-hook ()
  "Personal org-mode settings."
  (setq org-special-ctrl-a/e t
        org-startup-folded 'showeverything
        org-use-sub-superscripts '{}
        org-pretty-entities t
        org-log-done t
        ;; Sufficient unto the day is the evil thereof.
        org-deadline-warning-days 0
        ;; Export as HTML5 (default is XHTML).
        org-html-doctype "html5"
        org-html-postamble nil
        org-src-preserve-indentation t))
(add-hook 'org-mode-hook #'my-org-mode-hook)

;;;; Programming:

(setq gdb-many-windows t
      gdb-show-main t
      gdb-restore-window-configuration-after-quit t
      gdb-debuginfod-enable-setting t)

;; Turn on line numbers by default only in GUI mode.  In the terminal, there are
;; typically fewer columns, so don't waste them.  Tested at hook-fire time so
;; emacsclient frames created under --daemon get the same treatment.
(defun my-prog-mode-line-numbers-hook ()
  "Enable line numbers in graphical prog-mode buffers."
  (when (display-graphic-p)
    (display-line-numbers-mode 1)))
(add-hook 'prog-mode-hook #'my-prog-mode-line-numbers-hook)

(use-package editorconfig
  :config
  (setq editorconfig-trim-whitespaces-mode 'ws-butler-mode)
  (editorconfig-mode 1))

(with-eval-after-load 'eglot
  (define-key eglot-mode-map (kbd "C-c l r") #'eglot-rename)
  (define-key eglot-mode-map (kbd "C-c <f2>") #'eglot-rename))

;; Only configure the Claude Code IDE integration when the `claude' CLI is
;; available.
(when (executable-find "claude")
  (use-package claude-code-ide
    :straight (:type git :host github :repo "manzaltu/claude-code-ide.el")
    :bind ("C-c C-'" . claude-code-ide-menu)
    :init
    (setq claude-code-ide-terminal-backend 'ghostel)
    :config
    (claude-code-ide-emacs-tools-setup)))

;;;; Programming (Tree-sitter):

;; Only switch to a *-ts-mode when its grammar is available.
(defun my-treesit-p (lang)
  "Return non-nil if the tree-sitter grammar for LANG can be loaded."
  (and (treesit-available-p) (treesit-language-available-p lang)))

;; Languages that have a classic major mode: remap it to the ts-mode.
;; Deliberately omitted:
;; - c-mode -> c-ts-mode: the C setup below was written for the classic C mode
;; - sh-mode -> bash-ts-mode: the latter assumes Bash
;; - markdown-mode -> markdown-ts-mode: requires Emacs 31+ and possibly incompatible with obsidian.el
;; - rust-mode -> rust-ts-mode: done via rust-mode-treesitter-derive
(dolist (m '((python     python-mode     python-ts-mode)
             (javascript js-mode         js-ts-mode)
             (javascript javascript-mode js-ts-mode) ; alias in `auto-mode-alist'
             (json       js-json-mode    json-ts-mode)
             (css        css-mode        css-ts-mode)
             (toml       conf-toml-mode  toml-ts-mode)
             (go         go-mode         go-ts-mode)
             (lua        lua-mode        lua-ts-mode)))
  (when (my-treesit-p (nth 0 m))
    (add-to-list 'major-mode-remap-alist (cons (nth 1 m) (nth 2 m)))))

;; Languages with only a ts-mode: these register themselves in
;; `auto-mode-alist' only once their library is loaded, so do it up front.
(dolist (m '((yaml       "\\.ya?ml\\'"                            yaml-ts-mode)
             (dockerfile "\\(?:Docker\\|Container\\)file\\'"      dockerfile-ts-mode)
             (cmake      "\\(?:CMakeLists\\.txt\\|\\.cmake\\)\\'" cmake-ts-mode)
             (typescript "\\.ts\\'"                               typescript-ts-mode)
             (tsx        "\\.tsx\\'"                              tsx-ts-mode)
             (gomod      "/go\\.mod\\'"                           go-mod-ts-mode)))
  (when (my-treesit-p (nth 0 m))
    (add-to-list 'auto-mode-alist (cons (nth 1 m) (nth 2 m)))))

;;;; Programming (Tags):

;; Projectile dropped its tags support in v3.4.0, so `my-regenerate-tags' below
;; stands in for `projectile-regenerate-tags'.
;;
;; The file list comes from Projectile rather than letting Ctags walk the tree
;; itself, so the table covers exactly the files Projectile indexes: .gitignore,
;; .projectile and the globally ignored lists are all honored.

;; Suppress "Keep current list of tags tables also?"
(setq tags-add-tables nil)
;; Suppress "Tags file path/to/TAGS has changed, read new contents? (y or n)"
(setq tags-revert-without-query t)

(defvar my-tags-file-name "TAGS"
  "Name of the tags file, relative to the project root.
\"TAGS\" is in `projectile-globally-ignored-files' by default, which is
what keeps the generated file out of the project's own file list; change
one and change the other.")

(defun my-tags-visit-table ()
  "Point tags commands at the current project's tags file, if it has one.
Sets `tags-file-name' buffer-locally rather than globally, so that buffers
from different projects can use different tables in one session.  With it
set, \\[xref-find-definitions] resolves through the etags backend instead
of prompting for a tags table."
  (when-let* ((root (projectile-project-root))
               (tags-file (expand-file-name my-tags-file-name root))
               ((file-exists-p tags-file))
               ((not (equal tags-file tags-file-name))))
    ;; `visit-tags-table' rejects a file that is not a valid tags table, and a
    ;; truncated or half-written TAGS should not stop the file from opening.
    (with-demoted-errors "Error loading tags file: %S"
      (visit-tags-table tags-file t))))

(add-hook 'find-file-hook #'my-tags-visit-table)

(defvar my-tags-program-options nil
  "Extra arguments passed to Ctags by `my-regenerate-tags'.
For example, (\"--kinds-C=+px\") to also tag prototypes and externs.")

(defvar my-tags-program 'unset
  "Ctags executable used by `my-regenerate-tags', or nil if there is none.
The value `unset' means detection has not run yet; name an executable
here from local-init.el to skip detection entirely.")

(defun my-tags-ensure-program ()
  "Return the Ctags executable to use, detecting it on the first call.
Only Universal or Exuberant Ctags will do, and the program's name is not
enough to establish that: BSD ctags, which is what /usr/bin/ctags is on
macOS, understands neither `-e' nor `-L', while some distributions ship
Universal Ctags as `etags' or `ctags-universal'.  Detection spawns a
subprocess, so it is deferred to first use instead of run during startup."
  (when (eq my-tags-program 'unset)
    (setq my-tags-program
      (seq-some
        (lambda (name)
          (when-let* ((exe (executable-find name)))
            (with-temp-buffer
              (ignore-errors (call-process exe nil t nil "--version"))
              (goto-char (point-min))
              (and (looking-at-p "\\(?:Universal\\|Exuberant\\) Ctags") exe))))
        '("ctags" "ctags-universal" "universal-ctags" "etags"))))
  my-tags-program)

(defvar my-tags-process nil
  "The tags generation process started by `my-regenerate-tags', if any.")

(defun my-regenerate-tags ()
  "Regenerate the tags file at the root of the current project.
Indexes the files Projectile lists for the project, writes
`my-tags-file-name' to the project root, and then points the project's
buffers at the result so \\[xref-find-definitions] picks it up.

Runs asynchronously, since Ctags over a large tree takes long enough that
blocking Emacs for it would be unpleasant.  Ctags output goes to `*ctags*'."
  (interactive)
  (when (process-live-p my-tags-process)
    (user-error "A tags file is already being regenerated"))
  (let* ((program (or (my-tags-ensure-program)
                    (user-error "No Universal or Exuberant Ctags in `exec-path'")))
          (root (projectile-acquire-root))
          (files (or (projectile-project-files root)
                   (user-error "Projectile lists no files in %s" root)))
          (tags-file (expand-file-name my-tags-file-name root))
          (list-file (make-temp-file "my-tags-"))
          ;; Ctags records file names as it is given them, so running it from
          ;; the project root over the relative names Projectile returns yields
          ;; a table of root-relative paths, which is how the etags reader
          ;; expects to find them named relative to the TAGS file.
          (default-directory root))
    ;; The list reaches Ctags through a temp file rather than stdin because
    ;; writing a long list into a pipe blocks Emacs whenever the pipe fills,
    ;; which would undo the point of running the process asynchronously.
    (with-temp-file list-file
      (insert (mapconcat #'identity files "\n") "\n"))
    (with-current-buffer (get-buffer-create "*ctags*")
      (erase-buffer))
    (setq my-tags-process
      (make-process
        :name "ctags"
        :buffer "*ctags*"
        :command (append (list program "-e" "-L" list-file "-f" tags-file)
                   my-tags-program-options)
        :connection-type 'pipe
        :noquery t
        :sentinel
        (lambda (process _event)
          (unless (process-live-p process)
            (when (file-exists-p list-file)
              (delete-file list-file))
            (if (and (eq (process-status process) 'exit)
                  (zerop (process-exit-status process)))
              (progn
                ;; Buffers that already point at this table need nothing:
                ;; `tags-revert-without-query' rereads the changed file.
                (dolist (buffer (projectile-project-buffers root))
                  (with-current-buffer buffer
                    (my-tags-visit-table)))
                (message "Regenerated %s (%d files)" tags-file (length files)))
              (message "Regenerating %s failed; see the *ctags* buffer"
                tags-file))))))
    (message "Regenerating %s (%d files)..." tags-file (length files))))

(defvar my-tags-update-on-save-max-size (* 32 1024 1024)
  "Largest tags file `my-tags-update-on-save-mode' will rewrite, in bytes.
An update replaces one file's section, so Ctags only reparses that file,
but the table is still written out whole: the cost of a save tracks the
size of the table rather than the size of the edit.  Past this size the
update is skipped and the table is left to `my-regenerate-tags' - a
kernel tree's table runs into gigabytes, where rewriting it on every save
would be painful.  nil means never skip.

Safe as a directory-local variable, so a project that wants a different
threshold can say so without touching the global value.")

(put 'my-tags-update-on-save-max-size 'safe-local-variable
  (lambda (value) (or (null value) (natnump value))))

(defvar my-tags-size-warned nil
  "Tags files already reported as too large to update on save.")

(defun my-tags-update-file ()
  "Refresh the saved buffer's entries in its project's tags file.
Splices out the file's own section and has Ctags write a fresh one, so
only the saved file is reparsed; see `my-tags-update-on-save-max-size'
for the part of the cost that does not shrink with the edit.  Does
nothing until the project has a tags file to update, which
\\[my-regenerate-tags] creates."
  (when-let* ((program (my-tags-ensure-program))
               (file buffer-file-name)
               (root (projectile-project-root))
               ((file-in-directory-p file root))
               (tags-file (expand-file-name my-tags-file-name root))
               ;; Saving the table would otherwise re-enter this hook with the
               ;; table itself as the file to index, and never stop.
               ((not (equal file tags-file)))
               ((file-exists-p tags-file)))
    (if (and my-tags-update-on-save-max-size
          (> (file-attribute-size (file-attributes tags-file))
            my-tags-update-on-save-max-size))
      (unless (member tags-file my-tags-size-warned)
        (push tags-file my-tags-size-warned)
        (message "%s is over %s; leaving it to %s"
          tags-file
          (file-size-human-readable my-tags-update-on-save-max-size 'iec)
          (substitute-command-keys "\\[my-regenerate-tags]")))
      (let ((relname (file-relative-name file root))
             (default-directory root))
        (with-current-buffer (or (get-file-buffer tags-file)
                               (find-file-noselect tags-file))
          (save-excursion
            (let ((inhibit-read-only t))
              ;; A section runs from its own "\f\n" header up to the next
              ;; one, so dropping the stale section and letting Ctags append
              ;; a fresh one at the end is a complete update.
              (goto-char (point-min))
              (when (search-forward (format "\f\n%s," relname) nil t)
                (let ((start (match-beginning 0)))
                  (search-forward "\f\n" nil 'move)
                  (delete-region start (if (eobp) (point) (- (point) 2)))))
              (goto-char (point-max))
              ;; stderr is discarded rather than merged into the buffer: a
              ;; Ctags warning landing in the table would corrupt it.
              (apply #'call-process program nil '(t nil) nil
                (append (list "-e" "-f" "-")
                  my-tags-program-options
                  (list relname)))))
          (let ((save-silently t)
                 (message-log-max nil))
            (save-buffer 0)))
        ;; Completion is the one consumer that reads the table as a whole, so
        ;; it is also the one thing that cannot be updated in place.
        (setq-default tags-completion-table nil)))))

(define-minor-mode my-tags-update-on-save-mode
  "Keep the current project's tags file current as its files are saved.

Off by default, and deliberately so: even an incremental update rewrites
the whole tags file, so the cost of a save follows the size of the table.
In a tree large enough for that to hurt the update is skipped anyway -
see `my-tags-update-on-save-max-size'.

Projects without a tags file are untouched; create one with
\\[my-regenerate-tags] first.  Toggle with \\[my-tags-update-on-save-mode]."
  :global t
  (if my-tags-update-on-save-mode
    (add-hook 'after-save-hook #'my-tags-update-file)
    (remove-hook 'after-save-hook #'my-tags-update-file)))

(with-eval-after-load 'projectile
  ;; `C-c p R' ran `projectile-regenerate-tags' before Projectile v3.4.0, but
  ;; that key is now `projectile-replace-review'; `G' (generate) is unbound.
  (define-key projectile-command-map (kbd "G") #'my-regenerate-tags)
  (define-key projectile-command-map (kbd "U") #'my-tags-update-on-save-mode))

;;;; Common Lisp:

;; Add extensions
(add-to-list 'auto-mode-alist '("\\.sbclrc\\'" . lisp-mode)) ; SBCL config file
(add-to-list 'auto-mode-alist '("\\.cl\\'" . lisp-mode)) ; *.cl files

(defun my-lisp-mode-hook ()
  "Load slime on first lisp-mode entry."
  (setq indent-tabs-mode nil)
  (unless (featurep 'slime)
    (require 'slime)
    (normal-mode)))

(when (executable-find "sbcl")
  ;; The lisp-mode hook above loads slime on first use via `require'.
  (use-package slime
    :defer t)
  (add-hook 'lisp-mode-hook #'my-lisp-mode-hook)
  (setq inferior-lisp-program "sbcl"))

;;;; C-family Programming Languages:

;; Derived from both:
;; https://stackoverflow.com/a/1450454
;; https://www.emacswiki.org/emacs/BackspaceWhitespaceToTabStop
;; (c) Trey Jackson, epich; CC BY-SA 4.0
(defun my-backspace-whitespace-to-tab-stop ()
  "Delete whitespace backwards to the next tab-stop, otherwise delete one character."
  (interactive)
  (if indent-tabs-mode
      (call-interactively 'backward-delete-char)
    (let ((movement (% (current-column) tab-width))
          (p (point)))
      (when (= movement 0) (setq movement tab-width))
      ;; Account for edge case near beginning of buffer
      (setq movement (min (- p 1) movement))
      (save-match-data
        (if (string-match "[^\t ]*\\([\t ]+\\)$" (buffer-substring-no-properties (- p movement) p))
            (backward-delete-char (- (match-end 1) (match-beginning 1)))
          (call-interactively 'backward-delete-char))))))

(with-eval-after-load 'cc-mode
  (define-key c-mode-base-map (kbd "C-m") 'c-context-line-break))

(defun my-c-mode-common-hook ()
  (setq-local c-auto-align-backslashes nil)
  (local-set-key (kbd "DEL") 'my-backspace-whitespace-to-tab-stop))

(add-hook 'c-mode-common-hook #'my-c-mode-common-hook)

;; Format C/C++ buffers on save when `clang-format' is available and the file
;; lives in a project with a `.clang-format' file.
(when (executable-find "clang-format")
  (use-package clang-format
    :commands (clang-format-buffer))
  (defun my-clang-format-on-save ()
    "Run `clang-format-buffer' if a `.clang-format' file exists in the project."
    (when (and buffer-file-name
               (locate-dominating-file buffer-file-name ".clang-format"))
      (clang-format-buffer)))
  (defun my-clang-format-setup ()
    "Install a buffer-local before-save hook to run clang-format."
    (add-hook 'before-save-hook #'my-clang-format-on-save nil t))
  (add-hook 'c-mode-hook #'my-clang-format-setup)
  (add-hook 'c++-mode-hook #'my-clang-format-setup))

;;;; C:

(setq-default c-tab-always-indent nil)

;; If supported, use Doxygen style for C/C++ rather than the GtkDoc.
(setq-default c-doc-comment-style
              '((java-mode . javadoc)
                (pike-mode . autodoc)
                (c-mode    . doxygen)
                (c++-mode  . doxygen)))

(setq c-default-style "linux")

;; C styles based on path patterns.  The value can either be a string (e.g.,
;; "linux") or a function.  The path patterns are tested from first to last, and
;; the first match wins.  Buffers whose path matches no pattern fall through to
;; CC-mode's own `c-default-style' (set above).
;;
;; local-init.el can add entries for the local machine.
(defvar my-c-dir-styles
  '(("linux" . "linux")
    ("freebsd" . "bsd")
    ("openbsd" . "bsd")
    ("gnu" . "gnu"))
  "Mapping between path patterns and C coding style.")

(when *is-linux*
  (add-to-list 'my-c-dir-styles '("/usr/src" . "linux")))
(when *is-bsd*
  (add-to-list 'my-c-dir-styles '("/usr/src" . "bsd")))

(defun my-c-style-from-path ()
  "Set C style based on its path pattern."
  (let ((style (assoc-default buffer-file-name my-c-dir-styles
                              (lambda (pattern path)
                                (and (stringp path)
                                     (string-match pattern path))))))
    (cond
     ((stringp style) (c-set-style style))
     ((functionp style) (funcall style)))))

(add-hook 'c-mode-hook #'my-c-style-from-path)

;;;; Just:

(use-package just-mode
  :mode (("\\.just\\'" . just-mode)
         ("[Jj]ustfile\\'" . just-mode)))

;;;; Makefile:

(add-to-list 'auto-mode-alist '("\\.mak\\'" . makefile-gmake-mode))

(defun my-makefile-gmake-mode-hook ()
  "Use real tabs in Makefiles."
  (setq indent-tabs-mode t
        tab-width 8))
(add-hook 'makefile-gmake-mode-hook #'my-makefile-gmake-mode-hook)

;;;; Meson:

(use-package meson-mode
  :mode (("meson\\.build\\'" . meson-mode)
         ("meson_options\\.txt\\'" . meson-mode)))

;;;; Shell:

(setq sh-styles-alist
      '(("my-sh"
         (sh-basic-offset . 2)
         (sh-first-lines-indent . 0)
         (sh-indent-after-case . +)
         (sh-indent-after-do . +)
         (sh-indent-after-done . 0)
         (sh-indent-after-else . +)
         (sh-indent-after-if . +)
         (sh-indent-after-loop-construct . +)
         (sh-indent-after-open . +)
         (sh-indent-comment . t)
         (sh-indent-for-case-alt . +)
         (sh-indent-for-case-label . 0)
         (sh-indent-for-continuation . +)
         (sh-indent-for-do . 0)
         (sh-indent-for-done . 0)
         (sh-indent-for-else . 0)
         (sh-indent-for-fi . 0)
         (sh-indent-for-then . 0))))
(defun my-sh-set-shell-hook ()
  "Apply the `my-sh' style to shell-script buffers."
  (sh-load-style "my-sh"))
(add-hook 'sh-set-shell-hook #'my-sh-set-shell-hook)

;;;; Nushell:

(use-package nushell-mode
  :mode "\\.nu\\'")

;;;; Lua:

(use-package lua-mode
  :mode "\\.lua\\'")

;;;; Go:

(use-package go-mode
  :mode "\\.go\\'")

;;;; Rust:

(use-package rust-mode
  :mode "\\.rs\\'"
  :init
  ;; Derive from `rust-ts-mode' (keeping rust-mode's rustfmt support) when the
  ;; grammar is available.  Must be set before rust-mode is loaded.
  (setq rust-mode-treesitter-derive (my-treesit-p 'rust))
  (when (executable-find "rustfmt")
    (setq rust-format-on-save t)))

;;;; Nix:

(use-package nix-mode
  :mode "\\.nix\\'")

;;;; Local Changes:

(let ((local-init (my-emacs-d-path "local-init.el")))
  (when (file-exists-p local-init)
    (load-file local-init)))

(setq custom-file (my-emacs-d-path "custom.el"))
(when (file-exists-p custom-file)
  (load-file custom-file))

;;; init.el ends here
