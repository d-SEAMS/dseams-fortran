Guests in a pore
================

This page finds the axis of a pore, the density around it, and the contacts of
every guest with the wall. The example builds its own pore, so the numbers can be
checked by hand.

The wall is a tube of ten rings with twelve atoms each, 6 angstrom from the axis.
Ten guests sit on the axis, 2 angstrom apart.

.. literalinclude:: ../../../example/pore.f90
   :language: fortran

.. code-block:: bash

   fpm run --example pore

.. code-block:: text

   centre  10.0  10.0
   guests in each shell  10   0   0   0
   wall in each shell     0   0 120   0
   distance to the wall 6.0
   contacts of a guest 36

Each shell is 2.5 angstrom wide, so the wall lies in the third one. A guest has
the twelve atoms of its own ring at 6 angstrom. The next ring on either side lies
at 6.3 angstrom, inside the cutoff, which makes 36.

Choose the pore
---------------

``frame%pore`` takes the longest edge of the cell and the periodic centroid of
``framework_type``. Name the type of the wall, so that the centre depends on the
wall alone. Give ``centre`` in fractional coordinates when the cell has more than
one pore.

``frame%pore_profiles`` has three profiles: against the distance from the axis,
the angle about it and the place along it. The volume of a bin counts only the
part inside the cell, so the density stays right up to its corners. For a slab,
``frame%density_profile`` gives the density along an edge of the cell or along a
direction.
