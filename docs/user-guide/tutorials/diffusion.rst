Diffusion and reorientation
===========================

Two short programs in one file turn a trajectory into a diffusion coefficient
and into the decay of a direction. Both make a trajectory whose answer is known.

Every atom of the first one moves by up to 0.5 angstrom along x, y and z in each
frame. The variance of such a step is 1/12 in each of them, so the coefficient is
1/24, about 0.04 square angstrom for each frame. The direction of the second one
turns by nine degrees in each frame, so its correlation is a cosine.

.. literalinclude:: ../../../example/diffusion.f90
   :language: fortran

.. code-block:: bash

   fpm run --example diffusion

.. code-block:: text

   diffusion coefficient 0.04
   exponent of time 1.0
   lag    c1    c2
     0  1.00  1.00
    10  0.00 -0.50
    20 -1.00  1.00

``push`` takes one frame at a time. With ``box`` the positions may be wrapped:
every step is the nearest image of the one before. No atom may move by more than
half the cell between two saved frames. Without ``box`` the positions are taken
as a whole path.

An ``exponent`` near one means that the displacement grows linearly and the
coefficient has a meaning. Ballistic motion at short times has an exponent of
two, and a caged atom has one below one. Move ``t_start`` and ``t_end`` to where
it is one. ``axis`` in ``new_displacement`` splits the displacement into the part
along a direction and the part across it, as for water in a channel, and ``dt``
is the time from one saved frame to the next.

``c1`` is the mean cosine of the angle turned by, and ``c2`` its second Legendre
polynomial, which infrared and NMR experiments see. For water, push ``bisector``
or ``hh_unit`` of ``frame%water_vectors``. ``turn%fit`` gives the integral of
each curve up to where it first reaches zero, and the decay time of one
exponential through it.

``unwrap_positions`` returns the whole path of every atom across the boundaries
of the cell, and ``unwrap_centres`` that of every molecule. The accumulators do
not need them.
