Count hydrogen bonds in a mixed water frame
===========================================

Use the Fortran ``seams`` module to count hydrogen bonds in one saved
frame. Start with the mixed TIP4P dump from the examples. In this
file, oxygen is LAMMPS type 2 and hydrogen is type 1.

.. code-block:: bash

   curl -fsSLo water.lammpstrj \
     https://raw.githubusercontent.com/d-SEAMS/seams-core/v2.14.3/input/traj/exampleTraj.lammpstrj

Read the first frame with all its atom types. Pass the oxygen and
hydrogen type IDs to ``frame%hbonds`` so the count uses their coordinates
together. An oxygen-only read leaves the hydrogen positions unavailable.

Save this program as ``count_water_bonds.f90``.

.. code-block:: fortran

   program count_water_bonds
     use seams
     implicit none
     type(seams_frame) :: frame
     integer(seams_int) :: bonds

     call set_num_threads(1_seams_int)
     frame = new_frame()
     call frame%read("water.lammpstrj", frame=1_seams_int)
     bonds = frame%hbonds(oxygen_type=2_seams_int, hydrogen_type=1_seams_int)
     print '(a,i0)', "Hydrogen bonds: ", bonds
   end program count_water_bonds

With the engine installed, set ``SEAMS_FORTRAN_SRC`` to your Fortran
binding checkout and run the program from the directory containing
``water.lammpstrj``. See :doc:`../howto/build` for the other build modes.

.. code-block:: bash

   pkgdir=$(pkg-config --variable=libdir seams)
   export LD_LIBRARY_PATH="$pkgdir${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
   cc -c "$SEAMS_FORTRAN_SRC/src/dseams_once.c"
   gfortran -I "$SEAMS_FORTRAN_SRC" "$SEAMS_FORTRAN_SRC/seams.f90" \
     count_water_bonds.f90 dseams_once.o $(pkg-config --libs seams) -o count_water_bonds
   ./count_water_bonds

.. code-block:: text

   Hydrogen bonds: 460

The geometry defaults are a 3.5 angstrom oxygen neighbour cutoff, a
2.42 angstrom hydrogen-to-acceptor cutoff and a 30 degree angle cutoff.
Use the same cutoffs and type IDs when comparing counts between frames.
To track bond identities across frames and measure their lifetimes,
follow the `Python trajectory tutorial <https://python.dseams.info/tutorials/hydrogen-bonds.html>`_.
