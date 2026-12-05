Measure a radial distribution and coordination number
======================================================

Use the Fortran interface to d-SEAMS :cite:p:`goswamiDSEAMSDeferredStructural2020`
to count unlike neighbours in a periodic cell. This example creates two
cations of simulation type 1 and two anions of type 2 in a cube with
10 Å sides. Every coordinate and distance passed to ``seams`` is in
angstroms.

Build the periodic frame
------------------------

Each column of ``xyz`` stores one site's Cartesian coordinates in
``(x, y, z)`` order. The ``types`` array assigns one simulation type
to each column. Both types must be present in the frame to calculate
an unlike-species radial distribution.

Compute the RDF and the running count
--------------------------------------

The partial radial distribution ``g`` is dimensionless. It compares
the type-2 counts around type-1 sites with the counts expected at
the box-average type-2 density. The running coordination ``cn`` gives
the mean cumulative number of type-2 neighbours per type-1 site.

The Fortran methods return bin centres in ``r``. Use the upper edge
of the bin to describe the cumulative count. Here the width is 0.5 Å
and the third bin ends at 1.5 Å. Each cation has one anion in that
shell, at :math:`\sqrt{2}` Å.

Save this program as ``ion_structure.f90``.

.. code-block:: fortran

   program ion_structure
     use seams
     implicit none

     integer(seams_int), parameter :: cation = 1, anion = 2, bins = 8, shell_bin = 3
     real(seams_real), parameter :: edge = 10.0_seams_real, rmax = 4.0_seams_real
     real(seams_real), parameter :: shell_edge = shell_bin * rmax / bins
     real(seams_real), parameter :: xyz(3, 4) = reshape([ &
       1.0_seams_real, 0.0_seams_real, 1.0_seams_real, &
       2.0_seams_real, 0.0_seams_real, 2.0_seams_real, &
       7.0_seams_real, 0.0_seams_real, 7.0_seams_real, &
       8.0_seams_real, 0.0_seams_real, 8.0_seams_real], [3, 4])
     type(seams_frame) :: frame
     real(seams_real), allocatable :: r(:), g(:), cn(:)
     real(seams_real) :: first_shell

     call set_num_threads(1_seams_int)
     frame = new_frame()
     call frame%set_ortho(xyz, edge, edge, edge, types=[cation, anion, anion, cation])
     call frame%rdf(r, g, rmax=rmax, bins=bins, type_i=cation, type_j=anion)
     print '(a,i0)', 'RDF bins: ', size(g)

     call frame%running_cn(r, cn, rmax=rmax, bins=bins, type_i=cation, type_j=anion)
     print '(a,f3.1,a,f4.2)', 'Anions within ', shell_edge, ' Å per cation: ', cn(shell_bin)

     first_shell = frame%coordination(rmax=shell_edge, bins=shell_bin, type_i=cation, type_j=anion)
     print '(a,f4.2)', 'Direct coordination at the same edge: ', first_shell
   end program ion_structure

With the engine installed, set ``SEAMS_FORTRAN_SRC`` to your binding
checkout. See :doc:`../howto/build` for the supported build modes.

.. code-block:: bash

   pkgdir=$(pkg-config --variable=libdir seams)
   export LD_LIBRARY_PATH="$pkgdir${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
   cc -c "$SEAMS_FORTRAN_SRC/src/dseams_once.c"
   gfortran -I "$SEAMS_FORTRAN_SRC" "$SEAMS_FORTRAN_SRC/seams.f90" \
     ion_structure.f90 dseams_once.o $(pkg-config --libs seams) -o ion_structure
   ./ion_structure

.. code-block:: text

   RDF bins: 8
   Anions within 1.5 Å per cation: 1.00
   Direct coordination at the same edge: 1.00

For a trajectory, choose a cutoff that keeps the RDF shells inside the
minimum-image range. In a cubic periodic box this means at most half
the box length. Use the first RDF minimum to define your first shell.

See the :doc:`../../references` for publications.
