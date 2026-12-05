;; ==============================================================================
;; CRASH-PROOF MINIMALIST EMACS CONFIGURATION (.emacs)
;; Safe package manager with fallback to ensure UI, Fonts, and Themes always load
;; ==============================================================================

;; --- Package System Initialization ---
(require 'package)
(setq package-archives '(("melpa"   . "https://melpa.org")
                         ("nongnu"  . "https://gnu.org")
                         ("gnu"     . "https://gnu.org")))

(setq package-check-signature nil)
(package-initialize)

;; --- Safety Blanket Package Installer ---
;; If a package fails due to broken upstream dependencies, don't crash the file!
(defun my/safe-package-install (pkg)
  "Install a package safely without letting dependency errors crash startup."
  (condition-case err
      (unless (package-installed-p pkg)
        (unless package-archive-contents
          (package-refresh-contents))
        (package-install pkg))
    (error
     (message "Warning: Could not install %s due to upstream error: %s" pkg (error-message-string err)))))

;; Attempt to install features cleanly
(dolist (pkg '(use-package vertico marginalia modus-themes))
  (my/safe-package-install pkg))

(require 'use-package)
(setq use-package-always-ensure nil) ; Switched to nil so use-package doesn't crash later

;; ==============================================================================
;; 1. VISUAL PURIFICATION & TYPOGRAPHY (Nano-Emacs Inspired)
;; ==============================================================================

;; Set the default font to Ubuntu Mono (Will always run now!)
(set-face-attribute 'default nil :font "Ubuntu Mono" :height 150)
(set-face-attribute 'fixed-pitch nil :font "Ubuntu Mono" :height 150)

;; Purge standard heavy GUI clutter
(setq inhibit-startup-screen t)
(when (fboundp 'menu-bar-mode) (menu-bar-mode -1))
(when (fboundp 'tool-bar-mode) (tool-bar-mode -1))
(when (fboundp 'scroll-bar-mode) (scroll-bar-mode -1))
(when (fboundp 'tooltip-mode) (tooltip-mode -1))

;; Clean fringe look and visual line indicators
(fringe-mode '(8 . 8))
(global-display-line-numbers-mode 1)
(setq display-line-numbers-type 'relative) ; Modern relative tracking
(column-number-mode 1)
(global-hl-line-mode 1)                    ; Subtle line highlighting

;; Smooth scrolling settings
(setq scroll-margin 4
      scroll-conservatively 101
      scroll-step 1)

;; Make windows divider lines minimal and seamless
(set-face-inverse-video 'vertical-border nil)
(set-face-background 'vertical-border (face-background 'default))

;; ==============================================================================
;; 2. QUALITY OF LIFE COMMANDS (Buffers, Windows & Navigation)
;; ==============================================================================

;; --- Sound ---
(setq ring-bell-function 'ignore)

;; --- Smarter Buffer Switcher (Safely loaded only if installed successfully) ---
(when (fboundp 'vertico-mode)
  (vertico-mode 1)
  (setq vertico-cycle t))

(when (fboundp 'marginalia-mode)
  (marginalia-mode 1))

;; --- Seamless Windmove Integration (Alt + Arrow Keys) ---
;; Move focus instantly between active windows using Alt key directional binds
(windmove-default-keybindings 'meta) 

;; --- Safe Custom Window Management Commands ---
(global-set-key (kbd "M-2") 'split-window-below) ; Alt+2 splits horizontally
(global-set-key (kbd "M-3") 'split-window-right) ; Alt+3 splits vertically

;; --- Interactive Buffer Cleanups ---
(defun my/kill-inner-buffer ()
  "Kill the current working active buffer instantly without confirming."
  (interactive)
  (kill-buffer (current-buffer)))

(global-set-key (kbd "C-x k") 'my/kill-inner-buffer) ; Overrides default hook prompt

;; ==============================================================================
;; 3. DYNAMIC MODUS THEME MATRIX (GNOME DBUS Hooks)
;; ==============================================================================
;; Note: Modus themes come built-in with modern Emacs versions. 
;; If the package failed to download, it will naturally fall back to the built-in copy.
(use-package modus-themes
  :init
  (setq modus-themes-italic-constructs t
        modus-themes-bold-constructs t
        modus-themes-fringes 'subtle
        modus-themes-borders-style 'thin)
  :config
  (load-theme 'modus-operandi t))

(use-package dbus
  :ensure nil
  :config
  (defun my/set-modus-theme-by-gnome (namespace key value)
    "Switch Modus theme based on the GNOME color-scheme setting."
    (when (and (string= namespace "org.gnome.desktop.interface")
               (string= key "color-scheme"))
      (let ((scheme (car value)))
        (mapc #'disable-theme '(modus-operandi modus-vivendi))
        (cond
         ((string= scheme "prefer-dark")
          (load-theme 'modus-vivendi t))
         (t
          (load-theme 'modus-operandi t))))))

  (with-eval-after-load 'modus-themes
    (let ((init-scheme (dbus-call-method
                        :session
                        "org.freedesktop.portal.Desktop"
                        "/org/freedesktop/portal/desktop"
                        "org.freedesktop.portal.Settings"
                        "Read"
                        "org.gnome.desktop.interface"
                        "color-scheme")))
      (mapc #'disable-theme '(modus-operandi modus-vivendi))
      (if (and init-scheme (string= (caar init-scheme) "prefer-dark"))
          (load-theme 'modus-vivendi t)
        (load-theme 'modus-operandi t))))

  (dbus-register-signal
   :session
   "org.freedesktop.portal.Desktop"
   "/org/freedesktop/portal/desktop"
   "org.freedesktop.portal.Settings"
   "SettingChanged"
   #'my/set-modus-theme-by-gnome))
(custom-set-variables
 ;; custom-set-variables was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 '(package-selected-packages nil))
(custom-set-faces
 ;; custom-set-faces was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 )
