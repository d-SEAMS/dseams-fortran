Smooth collective variables
===========================

A bias or a path method needs a number that changes smoothly as a bond breaks,
and its gradient. The counts of ``frame%rings`` are whole numbers that jump.

Six oxygens form a hexagon with edges of 2.75 angstrom. The example moves one of
them outwards and prints the number of hexagons and its derivative by the place of
that molecule.

.. literalinclude:: ../../../example/collective.f90
   :language: fortran

.. code-block:: bash

   fpm run --example collective

.. code-block:: text

   pull  count   slope
   0.00  1.000   0.000
   0.75  0.994  -0.131
   1.00  0.760  -2.275
   1.25  0.139  -1.500
   1.50  0.003  -0.057

The molecule keeps both of its bonds at first, and the count stays at one. It then
falls to zero without a jump while the two bonds stretch.

Choose the weight of a bond
---------------------------

``seams_switch`` says how much of a bond two molecules have. It is one up to
``d0``, falls over about ``r0``, and is zero from ``d_max`` on. The default suits
the oxygens of water. Pass another one as ``new_collective(bond=seams_switch(...))``.

``rebuild`` lists the bonds and candidate rings, with a margin of ``skin``. Until
an atom has moved by half of that margin, the values from the same lists are those
of a fresh rebuild. ``needs_rebuild`` tells when that is over.

Variables and states
--------------------

The constants ``SEAMS_CV_...`` name the variables: rings, atoms on rings, pairs of
hexagons, prisms, cage labels and the size of a cluster. A state is a product of
smooth steps in them. It answers a question such as "does the frame have more than
twenty hexagons in a compact cluster" with a number from zero to one.

.. code-block:: fortran

   integer(seams_int) :: frozen
   real(seams_real), allocatable :: chi(:), pull(:, :, :)

   frozen = 0
   call variables%add_clause(frozen, SEAMS_CV_RING_COUNT, 20.0_seams_real, 1.0_seams_real, arg=6)
   call variables%add_clause(frozen, SEAMS_CV_GYRATION_RG2, 60.0_seams_real, 5.0_seams_real, &
     above=.false.)
   call variables%states(frame, chi, pull)

A zero opens a new state, and the call returns its number. ``chi(frozen)`` is how far
the frame lies in it, and ``pull(:, :, frozen)`` its gradient.
