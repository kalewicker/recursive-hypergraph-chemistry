(require :asdf)

(let* ((script-directory (uiop:pathname-directory-pathname *load-truename*))
       (root (uiop:pathname-parent-directory-pathname script-directory)))
  (asdf:load-asd (merge-pathnames "rhg.asd" root))
  (asdf:load-system "rhg"))

(uiop:quit (rhg.cli:main (uiop:command-line-arguments)))
