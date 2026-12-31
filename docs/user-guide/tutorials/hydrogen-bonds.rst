Measure hydrogen-bond geometry and lifetimes
============================================

Use the Fortran ``seams`` module :cite:p:`goswamiDSEAMSDeferredStructural2020`
to count hydrogen bonds in one saved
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
binding checkout and run the counting program from the directory
containing ``water.lammpstrj`` (see :doc:`../howto/build` for the other
build modes).

.. code-block:: bash

   pkgdir=$(pkg-config --variable=libdir seams)
   export LD_LIBRARY_PATH="$pkgdir${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
   cc -c "$SEAMS_FORTRAN_SRC/src/dseams_once.c"
   gfortran -I "$SEAMS_FORTRAN_SRC" "$SEAMS_FORTRAN_SRC/seams.f90" \
     count_water_bonds.f90 dseams_once.o $(pkg-config --libs seams) -o count_water_bonds
   ./count_water_bonds

.. code-block:: text

   Hydrogen bonds: 460

That counting program reports 460 hydrogen bonds under the default
geometry cutoffs: 3.5 A between oxygen neighbours, 2.42 A from hydrogen
to acceptor, and 30 degrees for the bond angle. Use the same cutoffs and
type IDs when comparing counts between frames.

Identify individual bonds
-------------------------

A single count omits bond persistence across frames. Use
``frame%directed_hbonds`` to return donor, hydrogen and acceptor atom
IDs and their geometric distances and angle. The donor and acceptor
sets are independent, so a mixed water/framework trajectory can use
different types for its two sets.

The following example uses the small dimer supplied in the Fortran
checkout. Its two oxygen atoms have IDs 11 and 21, and the hydrogen
with ID 12 donates one bond.

Measure persistence
-------------------

The native lifetime accumulator takes one pair of ID arrays per saved
frame. Push empty arrays when no bonds exist; omitting that frame
would shift the time grid. The time interval ``dt`` gives the spacing
between saved frames (as opposed to the integration step), and the maximum lag
is measured in saved frames. Repeated copies of the same donor-
acceptor pair in a frame count only once.

This example adds one pair, removes it, then adds it again.

.. literalinclude:: ../../../example/hbond_lifetime.f90
   :language: fortran

From the Fortran binding checkout, run the lifetime example with
FPM_LDFLAGS and LD_LIBRARY_PATH set for your installed engine as
described in :doc:`../howto/build`:

.. code-block:: bash

   fpm run --example hbond_lifetime_demo

.. code-block:: text

   Directed bonds: 1
   lag(ps) intermittent continuous origins
     0.0     1.000000     1.000000 3
     0.5     0.000000     0.000000 2
     1.0     1.000000     0.000000 1

The intermittent curve checks that lifetime example output for pairs
that remain bonded at both the origin and lag, ignoring intermediate
breaks. Continuous survival requires the bond to stay intact across
every saved frame in between. Only the intermittent curve returns to one
in this synthetic sequence.

.. figure:: ../../_static/hbond-break-return.svg
   :alt: Intermittent and continuous hydrogen-bond curves for a bond that breaks and reforms.

   The intermittent correlation recovers when the bond returns at
   1 ps. Continuous survival remains zero.

For a trajectory, replace the three synthetic pushes with a loop over
the saved frames:

.. code-block:: fortran

   do i = 1, path_nframes(path)
     call frame%read(path, frame=i, type_filter=-1_seams_int)
     call frame%directed_hbonds([2_seams_int], [2_seams_int], edges, hydrogen_type=1_seams_int)
     call lifetime%push(edges%donor, edges%acceptor)
   end do
   call lifetime%curve(time, intermittent, continuous, origins)
   call lifetime%fit(tau_c_int, tau_c_exp, tau_s_int, tau_s_exp)

Here ``path`` is the trajectory file, and ``path_nframes(path)`` gives
the number of saved frames. ``lifetime%fit`` integrates and fits single
exponentials to both correlation curves over an optional ``t_start`` to
``t_end`` window. Construct ``lifetime`` using the trajectory's frame
spacing and desired maximum lag. Atom IDs must remain stable across
the trajectory. Shorter-lived breaks than the sampling interval are
unresolved, and long lags have fewer eligible origin frames.

See the :doc:`../../references` for publications.
