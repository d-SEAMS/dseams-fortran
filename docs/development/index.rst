Development
===========

This repository is the Fortran side. The engine, ``include/seams.h``
and ``libseams_lang`` are developed in
`seams-core <https://github.com/d-SEAMS/seams-core>`_. An analysis or
a C API change lands there first and is bound here afterwards. The
contributing guide at the repository root is the contract for that
split. The package version matches the seams-core release it binds.

Build the manual
----------------

From the repository root, with FORD 7, Sphinx, Shibuya, MyST Parser,
and sphinxcontrib-bibtex installed:

.. code-block:: bash

   ford ford.md
   python3 docs/check_api_coverage.py build/ford
   sphinx-build -W -b html docs build/html
   python3 docs/assemble_site.py build/html build/ford
   python3 docs/check_site.py build/html
   python3 docs/seo.py --check build/html

``ford.md`` is the FORD project file. It reads ``src/`` and writes
``build/ford``. The coverage check reads the public names in
``seams``, ``seams_c`` and ``seams_kinds`` and fails if a name has no
page. ``seams_support`` is the reference-counted handle box and is
excluded. The assemble step copies the FORD tree to
``build/html/api/generated`` and rewrites the two link forms FORD
7.0.13 gets wrong. The site check wants the recordings and every
local link, and the SEO check wants one title, one canonical link and
one set of social tags per page. Open ``build/html/index.html``.

Run the package
---------------

.. code-block:: bash

   export FPM_LDFLAGS="-L$PREFIX/lib -Wl,-rpath,$PREFIX/lib"
   export LD_LIBRARY_PATH="$PREFIX/lib"
   export OMP_NUM_THREADS=1
   fpm test
   fpm run --example cubic
   fpm run --example minimal -- input/traj/genice_sI.lammpstrj
   meson setup build/meson -Dseams_libdir="$PREFIX/lib"
   meson test -C build/meson --print-errorlogs

``$PREFIX`` is an install of the matching seams-core release. A
local build tree works the same way: ``libseams.so`` is in
``bbdir/src`` and ``libseams_lang.so`` is in ``bbdir/bindings``.

Releases follow seams-core. The steps, from a clean clone to the
fortran-lang fpm registry, are in
``docs/orgmode/contributing/developer/release.org``. Fragments in
``changelog.d/`` are the unreleased notes.
