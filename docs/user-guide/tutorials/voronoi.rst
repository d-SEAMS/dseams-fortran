Voronoi geometry in periodic boxes
==================================

The ordinary Voronoi cell of a generator contains positions closer
to that site than to any other site. Using the periodic construction
of Voro++ :cite:p:`rycroftVoro2009`, d-SEAMS
:cite:p:`goswamiDSEAMSDeferredStructural2020` computes certified cell
geometry.

The example in the Fortran checkout puts one generator in a periodic
cube of side 3 A. The cell fills the box, with volume 27 cubic angstroms
and surface area 54 square angstroms. All six faces touch translated
images of the same generator.

.. figure:: ../../_static/voronoi-one-site.svg
   :alt: One-site cubic Voronoi cell with six translated neighbouring generators.

   The six periodic images of one site support its cubic cell.

.. literalinclude:: ../../../example/voronoi_geometry.f90
   :language: fortran

Run the example from the Fortran binding checkout once the installed
engine sits on the link and library paths (:doc:`../howto/build`):

.. code-block:: bash

   fpm run --example voronoi_geometry_demo

.. code-block:: text

   Volume (angstrom cubed): 27.0
   Surface area (angstrom squared): 54.0
   Image faces: 6
   Vertices on first face: 4

The result is an owning ``seams_voronoi_geometry``. The ``volumes``
and ``surface_areas`` arrays follow the input frame's site order.
The ``site_offsets`` delimit faces and ``face_offsets`` delimit vertices,
both using zero-based offsets. The ``neighbours`` are one-based frame
indices. Columns in ``shifts`` are lattice translations and columns in
``vertex_offsets`` are Cartesian displacements in angstroms from the
generator rather than absolute coordinates.

For another trajectory, load the sites and their periodic cell then
call ``frame%voronoi(cells)``. The initial search radius is estimated
from site density; specifying ``seed_radius`` changes only the start of
the certified search. Include framework sites before tessellating if
they should bound the water cells, then select the water rows.
The inverse cell volume measures local packing rather than phase identity.

See the :doc:`../../references` for publications.
