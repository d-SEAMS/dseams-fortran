(require 'package)
(setq package-archives
      '(("gnu" . "https://elpa.gnu.org/packages/")
        ("melpa" . "https://melpa.org/packages/")))
(package-initialize)
(unless (require 'ox-rst nil t)
  (package-refresh-contents)
  (package-install 'ox-rst)
  (require 'ox-rst))

(require 'ox-publish)

(setq org-publish-project-alist
      '(("dseams-fortran-api"
         :base-directory "./orgmode/api/"
         :base-extension "org"
         :publishing-directory "./api/"
         :publishing-function org-rst-publish-to-rst
         :recursive t
         :headline-levels 4
         :with-author nil
         :with-toc nil
         :section-numbers nil)
        ("dseams-fortran-tutorials"
         :base-directory "./orgmode/tutorials/"
         :base-extension "org"
         :publishing-directory "./tutorials/"
         :publishing-function org-rst-publish-to-rst
         :recursive t
         :headline-levels 4
         :with-author nil
         :with-toc nil
         :section-numbers nil)
        ("dseams-fortran" :components ("dseams-fortran-api" "dseams-fortran-tutorials"))))

(org-publish "dseams-fortran" t)
