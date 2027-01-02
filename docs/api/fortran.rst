=======
Fortran
=======


``seams`` is the module a program uses. ``seams_c`` is the ``iso_c_binding``
image of ``include/seams.h``. Kinds come from ``iso_fortran_env``:
``seams_real`` is ``real64`` and ``seams_int`` is ``int32``, and both are
asserted equal to the C kinds at compile time. Coordinates are
``real(seams_real)`` with shape ``(3, n)``, x/y/z down the first index,
which is the same memory order as the C array.

The generated pages list every public symbol. They are

`seams <generated/module/seams.html>`_,
`seams_c <generated/module/seams_c.html>`_ and
`seams_kinds <generated/module/seams_kinds.html>`_.

The C API is the
`d-SEAMS reference <https://docs.dseams.info/reference/api.html>`_.

Arithmetic
----------

The loaded ``libseams`` selects the arithmetic and always has rgsafemath.
``pkg-config --variable=rgsafemath_version seams`` reports its version. The
engine sources bundle 0.9.0.

The defaults are ``fp64`` products and ``left`` sums. Set the environment
before starting the program. For example, in the Fortran checkout, compare
the wrapper tests using separate processes.

.. code:: bash

    SEAMS_PRODUCT=dot2 SEAMS_SUM=neumaier fpm test --target high
    SEAMS_PRODUCT=repro SEAMS_SUM=repro fpm test --target high

Each successful run prints ``fortran high ok``.

Readers
-------

``frame%read`` takes a filesystem path. LAMMPS dump and ``XYZ`` need nothing
beyond libseams. ``has_readcon()`` is true when that library reads ``EON``
``CON`` files, and ``has_chemfiles()`` is true when it reads ``PDB``, ``GRO`` and the
other chemfiles formats. Both ask the loaded engine the first time
either is called, behind an in-process once-guard (a C11
``<stdatomic.h>`` compare-and-swap, ``src/dseams_once.c``; no lock file, no
OS mutex, nothing a shared ``/tmp`` exposes to another user), and cache
the answer; concurrent calls from different threads never race:
every caller besides the probe runner blocks until the probe
finishes. ``probe_directory(dir)`` reports the directory those two calls
write into, or an empty ``dir`` when no candidate is writable; it uses a
subroutine with an ``intent(out)`` argument rather than a function for the
same reason given on ``temp_directory`` in ``src/seams_methods.f90``. A
program that branches on the queries runs against a libseams built
without those libraries and against one built with them.

Defaults
--------

A missing optional cutoff is 3.5 angstroms. ``CHILL`` and ``CHILL+`` default to
the cutoff graph and the published rule (``SEAMS_CHILL_PUBLISHED``).
Cages default to the seeded graph. Rings default to the cutoff graph
and a maximum size of 6. ``frame%read`` is 1-based. A negative
``type_filter`` keeps every atom. The ``typ`` argument of an analysis
selects one species in the frame; 0 means every species.

Analyses
--------

A frame has a procedure for every analysis of the C API. Its result is an
allocatable argument or a derived type with allocatable components. Atoms count
from one. An optional ``centres`` or ``partners`` selects atoms, and a list
without an atom is an error, except for ``centres``, which then give no value.

.. list-table::
   :header-rows: 1

   * - Question
     - Procedures
   * - Read a frame back or move it
     - ``positions``, ``types``, ``ids``, ``molecules``, ``cell``, ``set_positions``
   * - Order of a shell
     - ``tetrahedral_order``, ``local_structure_index``, ``ql``, ``soap``
   * - Cells
     - ``voronoi``, ``voronoi_radical``
   * - Bonds and rings
     - ``hydrogen_bonds``, ``ring_coverage``, ``rings%winding``, ``neighbours%chordless``,
       ``quenched_census``
   * - Densities and pores
     - ``density_profile``, ``pore``, ``pore_profiles``, ``host_guest``
   * - Molecules
     - ``molecule_centres``, ``molecule_dipoles``, ``water_vectors``

Three handles take one frame at a time: ``new_displacement``,
``new_reorientation`` and ``new_hbond_lifetime``. Each has ``push``, ``curve`` and
``fit``. ``new_collective`` makes the workspace for smooth collective variables.
``unwrap_positions``, ``unwrap_centres`` and ``orientation_order`` work on arrays.
The tutorials show
:doc:`diffusion <../user-guide/tutorials/diffusion>`,
:doc:`pores <../user-guide/tutorials/pores>` and
:doc:`collective variables <../user-guide/tutorials/collective-variables>`.

Populations from ``CHILL+``
---------------------------

``counts`` has nine elements. Element ``i`` is label ``i - 1``.

.. table::

    +---------------+--------------------------------+----------------+
    | element       | label                          | ``label_name`` |
    +===============+================================+================+
    | ``counts(1)`` | ``SEAMS_LABEL_CUBIC``          | cubic          |
    +---------------+--------------------------------+----------------+
    | ``counts(2)`` | ``SEAMS_LABEL_HEXAGONAL``      | hexagonal      |
    +---------------+--------------------------------+----------------+
    | ``counts(3)`` | ``SEAMS_LABEL_WATER``          | water          |
    +---------------+--------------------------------+----------------+
    | ``counts(4)`` | ``SEAMS_LABEL_INTERFACIAL``    | interfacial    |
    +---------------+--------------------------------+----------------+
    | ``counts(5)`` | ``SEAMS_LABEL_CLATHRATE``      | clathrate      |
    +---------------+--------------------------------+----------------+
    | ``counts(6)`` | ``SEAMS_LABEL_INTERCLATHRATE`` | interClathrate |
    +---------------+--------------------------------+----------------+
    | ``counts(7)`` | ``SEAMS_LABEL_UNCLASSIFIED``   | unclassified   |
    +---------------+--------------------------------+----------------+
    | ``counts(8)`` | ``SEAMS_LABEL_RECUBIC``        | reCubic        |
    +---------------+--------------------------------+----------------+
    | ``counts(9)`` | ``SEAMS_LABEL_REHEX``          | reHex          |
    +---------------+--------------------------------+----------------+

Cage codes are ``SEAMS_CAGE_WATER`` (0), ``SEAMS_CAGE_HEX`` (1),
``SEAMS_CAGE_CUBIC`` (2) and ``SEAMS_CAGE_BOTH`` (3).
``frame%cages`` then ``counts`` returns hexagonal, double-diamond, water,
both, in that order.

Power spectra from ``SOAP``
---------------------------

``frame%soap(values, jacobian, n_max, l_max, cutoff, sigma, stat, errmsg, route)``
computes the Smooth Overlap of Atomic Positions (SOAP) power spectrum of every atom and allocates ``values``.
Only ``values`` is required; every other argument is optional.
By default, ``n_max`` is 4 (at least 1), ``l_max`` is 4 (at least 0),
``cutoff`` is 3.5 angstroms and ``sigma`` is 0.5 angstroms. The spectra
use every atom of the frame; there is no type filter.

.. code:: fortran

    real(seams_real), allocatable :: values(:, :)
    call frame%soap(values, n_max=6, l_max=4, cutoff=4.5_seams_real, &
      sigma=0.4_seams_real)

In that spectrum array, ``values(:, i)`` stores the entries of atom ``i``, and ``size(values, 1)`` is
the number of entries of one atom. With the built-in backend, the
example above gives 105 (21 pairs of 6 radial functions and 5 degrees).

``libseams`` selects one of two backends when it is built. The built-in
backend uses ``n_max`` radial functions for all atom types together, giving
``n_max * (n_max + 1) / 2 * (l_max + 1)`` entries per atom (50 with the
defaults), and requires a periodic cell. The rgdesc backend assigns ``n_max``
radial functions to each of the ``T`` species in the frame. Each site
then receives ``n_max * T * (n_max * T + 1) / 2 * (l_max + 1)``
coefficients. Both
backends order entries as ``(k, k', l)`` with ``k <= k'`` and ``l`` fastest.
The two backends use different radial bases, so their spectra differ; the
radial functions of both are in the
`d-SEAMS reference <https://docs.dseams.info/reference/api.html>`_.

``route`` selects how the built-in backend takes the harmonics.
``SEAMS_SOAP_COMPONENT`` is the faster route. ``SEAMS_SOAP_ANGLE`` sums
over the spherical harmonics of the library. The two agree to rounding. The default
``SEAMS_SOAP_PROCESS`` takes the route that the environment variable
``SEAMS_SOAP`` names, or the faster one. The rgdesc backend has a route of
its own and returns ``SEAMS_ERR_ARG`` for the other two.

When ``jacobian`` is present, the call also allocates
``jacobian(3, natoms, size(values, 1), natoms)``. ``jacobian(k, j, p, i)``
is the derivative of ``values(p, i)`` by coordinate ``k`` of atom ``j``, per
A. Only a ``libseams`` with the rgdesc backend has the derivatives;
any other returns ``SEAMS_ERR_ARG`` and leaves both arrays unallocated.

Ownership
---------

A handle is a derived type with a final procedure. Assignment shares
the C object. ``close`` or the last finalizer destroys it. Result handles
(neighbour lists, rings, cages, fingerprints, and brine fronts) own
independent copies, so they outlive the closed frame. Keep each handle
on a single thread.

Errors
------

Pass ``stat`` and ``errmsg``, or neither. With neither, a failed call
stops the program with the library message. With ``stat``, the
``seams.h`` code is stored and the program continues. The
:doc:`error how-to <../user-guide/howto/errors>` is a negative box edge,
which returns ``SEAMS_ERR_BOX``.

Quickstart
----------

Eight cubic-ice sites. ``counts(1)`` is 8.

.. code:: fortran

    program quickstart
      use seams
      implicit none
      integer, parameter :: n = 8
      type(seams_frame) :: frame
      real(seams_real) :: xyz(3, n), lx, ly, lz
      integer(seams_int), allocatable :: labels(:), counts(:)
      lx = 2.75_seams_real * 4 / sqrt(3.0_seams_real)
      ly = lx
      lz = lx
      xyz = lx * reshape(real([0.0, 0.0, 0.0, 0.25, 0.25, 0.25, 0.5, 0.5, 0.0, &
        0.75, 0.75, 0.25, 0.5, 0.0, 0.5, 0.75, 0.25, 0.75, 0.0, 0.5, 0.5, &
        0.25, 0.75, 0.75], seams_real), [3, n])
      frame = new_frame()
      call frame%set_ortho(xyz, lx, ly, lz)
      call frame%chill_plus(labels, counts)
      print "(a,i0,a,i0)", "cubic ", counts(1), " of ", n
      if (counts(1) /= n) error stop "every site is cubic"
      call frame%close()
    end program quickstart

.. code:: text

    cubic 8 of 8

Cubic ice
---------

``example/cubic.f90`` (``fpm run --example cubic``) is the 64-atom cell,
one thread. The first line comes from ``version_text()`` and identifies
the libseams loaded by the program. Check this line together with the
rgsafemath version from the same installation when comparing arithmetic
settings.

.. code:: text

    version X.Y.Z
    atoms 64
    cubic 64
    counts_cubic 64
    q6_mean   0.62853936
    pairs 256
    rings6 128
    fraction6   1.00000000
    coordination   4.06349206
    ql6_first   0.62853936
    cages 0 64 0 0
    signature512 0 0
    rdf_bins 8 2049.208555
    hbonds 0
    density_bins 4    0.031232
    fingerprint 16
    contacts 0 0 0
    domain 0 0    0.000000
    prisms6 0
    monolayer6 128
    site0 8
    symmetry0 1
    brine 1    0.000000   12.701706
    q6bar_ice 64  0.62853936

``cages`` is hexagonal, double-diamond, neither, both. All 64 atoms are
double-diamond. ``site0`` is 8, water oxygen (``SEAMS_SITE_WATER_O`` in
``seams.h``). ``symmetry0`` is 1, ice Ic. ``q6bar_ice``
counts atoms above 0.36. The cell has no hydrogens, so ``hbonds`` is 0.
``signature512`` is 0 for this non-clathrate cell.

GenIce sI
---------

``example/minimal.f90`` (``fpm run --example minimal -- input/traj/genice_sI.lammpstrj``) reads the 46-atom sI cell. The
program checks at least 150 neighbour pairs, clathrate
``counts(5) == 46``, 48 five-rings, 54 six-rings, and a q6 mean above
0.5. It prints ``fortran example ok``. ``frame%signature("512", ...)``
on that cell returns 2 cages and 40 atoms.
