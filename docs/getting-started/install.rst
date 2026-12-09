Install
=======

The package links an installed ``libseams`` and does not build it.
Run these commands from a `seams-core <https://github.com/d-SEAMS/seams-core>`_
checkout whose release tag matches the Fortran package.

.. code-block:: bash

   meson setup build --prefix="$PREFIX" --libdir=lib -Dwith_tests=false
   meson install -C build

That installs ``libseams.so``, ``libseams_lang.so`` and ``seams.pc``
under ``$PREFIX``. Without ``-Dwith_tests=false`` the configure step
builds the engine's own test suite and asks for libraries only it
needs. The chemfiles, readcon-core, LAMMPS, GROMACS, OpenMM, PLUMED
and GPU backends are auto-detected; ``-Dwith_chemfiles=disabled``,
``-Dwith_readcon=disabled`` and the matching ``with_*`` options turn
them off for a faster build. Chemfiles is what makes PDB and GRO
readable. readcon-core (lode-org/readcon-core) is what makes EON CON
readable. LAMMPS dump and XYZ do not need either. After this package
is linked, ``has_chemfiles()`` and ``has_readcon()`` report which of
those two the loaded libseams actually has. A meson
install leaves the libraries libseams loads beside it without a
RUNPATH, so the loader also needs

.. code-block:: bash

   export LD_LIBRARY_PATH="$PREFIX/lib"

Use it from fpm
---------------

.. [[[cog
   import tomllib
   from pathlib import Path
   v = tomllib.loads(Path("fpm.toml").read_text())["version"]
   cog.outl()
   cog.outl(".. code-block:: toml")
   cog.outl()
   cog.outl("   [dependencies]")
   cog.outl(f'   dseams = {{ git = "https://github.com/d-SEAMS/dseams-fortran", tag = "v{v}" }}')
   cog.outl()
   ]]]

.. code-block:: toml

   [dependencies]
   dseams = { git = "https://github.com/d-SEAMS/dseams-fortran", tag = "v2.16.4" }

.. [[[end]]]

With ``seams.pc`` on ``PKG_CONFIG_PATH``:

.. code-block:: bash

   export FPM_LDFLAGS="$(pkg-config --libs-only-L seams) -Wl,-rpath,$(pkg-config --variable=libdir seams)"
   fpm build

Without pkg-config, name the directory that holds ``libseams.so``:

.. code-block:: bash

   export FPM_LDFLAGS="-L$SEAMS_LIB_DIR -Wl,-rpath,$SEAMS_LIB_DIR"

``examples/downstream`` is a separate fpm project with a path
dependency on this one. From that directory, ``fpm run`` prints

.. code-block:: text

   downstream: 8 of 8 waters are cubic ice

Other builds
------------

`Build with gfortran or meson <../user-guide/howto/build.html>`_
covers the single-file compile and a meson subproject. The next page
is a first program.
