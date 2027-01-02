! Copyright (c) d-SEAMS developers
!
!> Thin `iso_c_binding` image of `include/seams.h`.
!!
!! Every procedure is `bind(C)` to the C symbol of the same name,
!! except the string helpers at the bottom, which only pack Fortran
!! strings. Lengths that the C header types as `size_t` stay
!! `integer(c_size_t)`. A null pointer is `c_null_ptr`. This module
!! does not allocate result arrays and does not own handles: the
!! caller creates, sizes, and destroys them. The `seams` module is
!! the Fortran API.
module seams_c
  use, intrinsic :: iso_c_binding
  implicit none
  !> The call succeeded.
  integer(c_int), parameter :: SEAMS_OK = 0
  !> A required pointer is null.
  integer(c_int), parameter :: SEAMS_ERR_NULL = 1
  !> A number is outside the accepted range.
  integer(c_int), parameter :: SEAMS_ERR_RANGE = 2
  !> The cell is missing or has no volume.
  integer(c_int), parameter :: SEAMS_ERR_BOX = 3
  !> A caller argument is the wrong shape.
  integer(c_int), parameter :: SEAMS_ERR_ARG = 4
  !> The handle has no frame yet.
  integer(c_int), parameter :: SEAMS_ERR_STATE = 5
  !> An allocation failed.
  integer(c_int), parameter :: SEAMS_ERR_NOMEM = 6
  !> The library hit an internal failure.
  integer(c_int), parameter :: SEAMS_ERR_INTERNAL = 7
  !> CHILL+ rule from Nguyen and Molinero, 2015. Inclusive c_ij edges.
  integer(c_int), parameter :: SEAMS_CHILL_PUBLISHED = 0
  !> CHILL+ rule used by OVITO. The same thresholds, open edges.
  integer(c_int), parameter :: SEAMS_CHILL_OVITO = 1
  !> Neighbour graph of every pair inside the cutoff.
  integer(c_int), parameter :: SEAMS_GRAPH_CUTOFF = 0
  !> Mutual four-nearest neighbour graph.
  integer(c_int), parameter :: SEAMS_GRAPH_MUTUAL = 1
  !> Cage graph: mutual seeds and union completions.
  integer(c_int), parameter :: SEAMS_GRAPH_SEEDED = 2
  integer(c_int), parameter :: SEAMS_SOAP_PROCESS = 0
  integer(c_int), parameter :: SEAMS_SOAP_COMPONENT = 1
  integer(c_int), parameter :: SEAMS_SOAP_ANGLE = 2
  !> CHILL+ cubic-ice label.
  integer(c_int), parameter :: SEAMS_LABEL_CUBIC = 0
  !> Tetrahedral order over the four nearest partners.
  integer(c_int), parameter :: SEAMS_TETRAHEDRAL_NEAREST_FOUR = 0
  !> Tetrahedral order over every partner inside the cutoff.
  integer(c_int), parameter :: SEAMS_TETRAHEDRAL_WITHIN_CUTOFF = 1
  !> Write the hydrogen of every bond.
  integer(c_int), parameter :: SEAMS_HBOND_EDGE_WITH_H = 1
  !> Write the distance and the angle of every bond.
  integer(c_int), parameter :: SEAMS_HBOND_EDGE_WITH_GEOMETRY = 2

  !> Layout of a directed edge in the C API. Indices are zero-based.
  type, bind(C) :: seams_directed_hbond
    integer(c_int32_t) :: size, donor, hydrogen, acceptor
    real(c_double) :: d_ah, d_da, angle
  end type

  !> Layout of a hydrogen bond in the C API. Indices are zero-based.
  type, bind(C) :: seams_hbond_record
    integer(c_int32_t) :: size, donor, acceptor, hydrogen
    real(c_double) :: d_da, angle
  end type

  !> Borrowed Voronoi geometry arrays. The result handle owns this storage.
  type, bind(C) :: seams_voronoi_view
    integer(c_size_t) :: n_sites, n_faces, n_vertices
    type(c_ptr) :: volumes, surface_areas, site_offsets, face_areas
    type(c_ptr) :: neighbours, shifts, face_offsets, vertex_offsets
  end type seams_voronoi_view

  interface
  !> Version text, for example 2.14.2. The pointer is static; the caller does not free it.
    function seams_version_string() bind(C, name="seams_version_string")
      import :: c_ptr
      type(c_ptr) :: seams_version_string
    end function

  !> Thread-local detail of the last failing call on this thread. Never NULL.
    function seams_last_error() bind(C, name="seams_last_error")
      import :: c_ptr
      type(c_ptr) :: seams_last_error
    end function

  !> Set the OpenMP team used by later analysis. Zero restores the saved default.
    function seams_set_num_threads(n) bind(C, name="seams_set_num_threads")
      import :: c_int
      integer(c_int), value :: n
      integer(c_int) :: seams_set_num_threads
    end function

  !> Team width the next analysis call will request.
    function seams_get_num_threads() bind(C, name="seams_get_num_threads")
      import :: c_int
      integer(c_int) :: seams_get_num_threads
    end function

  !> Allocate an empty frame. NULL means allocation failed.
    function seams_system_create() bind(C, name="seams_system_create")
      import :: c_ptr
      type(c_ptr) :: seams_system_create
    end function

  !> Free a frame. NULL is ignored. Neighbour and ring handles keep their own copies.
    subroutine seams_system_destroy(sys) bind(C, name="seams_system_destroy")
      import :: c_ptr
      type(c_ptr), value :: sys
    end subroutine

  !> Store points and an orthorhombic cell. types and ids may be c_null_ptr.
    function seams_system_set_ortho(sys, xyz, n, ox, oy, oz, lx, ly, lz, types, ids) &
        bind(C, name="seams_system_set_ortho")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: sys
      real(c_double), intent(in) :: xyz(*)
      integer(c_int), value :: n
      real(c_double), value :: ox, oy, oz, lx, ly, lz
      type(c_ptr), value :: types, ids
      integer(c_int) :: seams_system_set_ortho
    end function

  !> Store points and a nine-number LAMMPS cell.
    function seams_system_set_frame(sys, xyz, n, box9, types, ids) &
        bind(C, name="seams_system_set_frame")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: sys
      real(c_double), intent(in) :: xyz(*)
      integer(c_int), value :: n
      real(c_double), intent(in) :: box9(*)
      type(c_ptr), value :: types, ids
      integer(c_int) :: seams_system_set_frame
    end function

  !> CHILL+ labels and nine population counts. counts is label order, 1-based in Fortran.
    function seams_chill_plus(sys, cutoff, typ, graph, rule, labels, counts) &
        bind(C, name="seams_chill_plus")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, graph, rule
      integer(c_int), intent(out) :: labels(*)
      integer(c_int), intent(out) :: counts(*)
      integer(c_int) :: seams_chill_plus
    end function

  !> Local q4 and q6 on the cutoff shell.
    function seams_q4q6(sys, cutoff, typ, q4, q6) bind(C, name="seams_q4q6")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ
      real(c_double), intent(out) :: q4(*)
      real(c_double), intent(out) :: q6(*)
      integer(c_int) :: seams_q4q6
    end function

  !> Build a cutoff or mutual neighbour list. out receives the handle.
    function seams_neighbours_build(sys, cutoff, typ, graph, out) &
        bind(C, name="seams_neighbours_build")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, graph
      type(c_ptr), intent(out) :: out
      integer(c_int) :: seams_neighbours_build
    end function

  !> Free a neighbour list. NULL is ignored.
    subroutine seams_neighbours_destroy(nb) bind(C, name="seams_neighbours_destroy")
      import :: c_ptr
      type(c_ptr), value :: nb
    end subroutine

  !> Borrow the neighbour CSR. The pointers are owned by the handle.
    function seams_neighbours_csr(nb, offsets, n_offsets, cols, nnz) &
        bind(C, name="seams_neighbours_csr")
      import :: c_ptr, c_int
      type(c_ptr), value :: nb
      type(c_ptr), intent(out) :: offsets, cols
      integer(c_int), intent(out) :: n_offsets, nnz
      integer(c_int) :: seams_neighbours_csr
    end function

  !> Primitive rings up to max_depth. out receives the handle.
    function seams_rings_find(sys, cutoff, typ, graph, max_depth, out) &
        bind(C, name="seams_rings_find")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, graph, max_depth
      type(c_ptr), intent(out) :: out
      integer(c_int) :: seams_rings_find
    end function

  !> Free a ring set. NULL is ignored.
    subroutine seams_rings_destroy(rings) bind(C, name="seams_rings_destroy")
      import :: c_ptr
      type(c_ptr), value :: rings
    end subroutine

  !> Count rings by size. counts(k) is the number of rings of size k-1 when the array is 1-based; a 0-based array stores size k at index k.
    function seams_rings_histogram(rings, counts, counts_len) &
        bind(C, name="seams_rings_histogram")
      import :: c_ptr, c_int
      type(c_ptr), value :: rings
      integer(c_int), intent(out) :: counts(*)
      integer(c_int), value :: counts_len
      integer(c_int) :: seams_rings_histogram
    end function

  !> Fraction of atoms that sit on a ring. size 0 counts every ring.
    function seams_rings_fraction(rings, size, fraction) bind(C, name="seams_rings_fraction")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: rings
      integer(c_int), value :: size
      real(c_double), intent(out) :: fraction
      integer(c_int) :: seams_rings_fraction
    end function

  !> Detail string stored on a handle. Survives a later call on another handle.
    function seams_handle_error(handle) bind(C, name="seams_handle_error")
      import :: c_ptr
      type(c_ptr), value :: handle
      type(c_ptr) :: seams_handle_error
    end function

  !> Number of points in the frame, or 0 when the handle is empty.
    function seams_system_count(sys) bind(C, name="seams_system_count")
      import :: c_ptr, c_int
      type(c_ptr), value :: sys
      integer(c_int) :: seams_system_count
    end function

  !> Read one 1-based frame. type_filter negative keeps every atom.
    function seams_system_read(sys, path, frame, type_filter) bind(C, name="seams_system_read")
      import :: c_ptr, c_int, c_char
      type(c_ptr), value :: sys
      character(kind=c_char), intent(in) :: path(*)
      integer(c_int), value :: frame, type_filter
      integer(c_int) :: seams_system_read
    end function

  !> Original CHILL labels. labels_len is at least the frame count.
    function seams_chill(sys, cutoff, typ, graph, rule, labels, labels_len, counts) &
        bind(C, name="seams_chill")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, graph, rule
      integer(c_int), intent(out) :: labels(*)
      integer(c_size_t), value :: labels_len
      integer(c_int), intent(out) :: counts(*)
      integer(c_int) :: seams_chill
    end function

  !> Local q_l and the Lechner-Dellago average on the cutoff shell.
    function seams_steinhardt(sys, cutoff, typ, order_l, ql, ql_len, qlbar, qlbar_len) &
        bind(C, name="seams_steinhardt")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, order_l
      real(c_double), intent(out) :: ql(*), qlbar(*)
      integer(c_size_t), value :: ql_len, qlbar_len
      integer(c_int) :: seams_steinhardt
    end function

  !> Hexagonal and double-diamond cage membership.
    function seams_cages(sys, cutoff, typ, graph, k, complete, out) bind(C, name="seams_cages")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, graph, k, complete
      type(c_ptr), intent(out) :: out
      integer(c_int) :: seams_cages
    end function

  !> Free a cage-membership handle. NULL is ignored.
    subroutine seams_cages_destroy(cages) bind(C, name="seams_cages_destroy")
      import :: c_ptr
      type(c_ptr), value :: cages
    end subroutine

  !> Disjoint cage population counts. The four counts sum to the atoms the search kept.
    function seams_cages_counts(cages, n_hex, n_cubic, n_water, n_both) &
        bind(C, name="seams_cages_counts")
      import :: c_ptr, c_int
      type(c_ptr), value :: cages
      integer(c_int), intent(out) :: n_hex, n_cubic, n_water, n_both
      integer(c_int) :: seams_cages_counts
    end function

  !> Closed cages whose ring census matches spec, for example 512.
    function seams_signature_cages(sys, cutoff, typ, graph, spec, n_cages, n_atoms) &
        bind(C, name="seams_signature_cages")
      import :: c_ptr, c_int, c_double, c_char, c_size_t
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, graph
      character(kind=c_char), intent(in) :: spec(*)
      integer(c_size_t), intent(out) :: n_cages, n_atoms
      integer(c_int) :: seams_signature_cages
    end function

  !> k-nearest neighbour list. mutual nonzero keeps the mutual graph.
    function seams_neighbours_knn(sys, k, cutoff, typ, mutual, out) &
        bind(C, name="seams_neighbours_knn")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: sys
      integer(c_int), value :: k, typ, mutual
      real(c_double), value :: cutoff
      type(c_ptr), intent(out) :: out
      integer(c_int) :: seams_neighbours_knn
    end function

  !> Partial radial distribution. A null column queries the length.
    function seams_rdf(sys, rmax, bins, type_i, type_j, r, g, count, cap, n_out, volume) &
        bind(C, name="seams_rdf")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys
      real(c_double), value :: rmax
      integer(c_int), value :: bins, type_i, type_j
      type(c_ptr), value :: r, g, count, volume
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n_out
      integer(c_int) :: seams_rdf
    end function

  !> Running coordination number along the partial RDF.
    function seams_running_cn(sys, rmax, bins, type_i, type_j, r, cn, cap, n_out) &
        bind(C, name="seams_running_cn")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys
      real(c_double), value :: rmax
      integer(c_int), value :: bins, type_i, type_j
      type(c_ptr), value :: r, cn
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n_out
      integer(c_int) :: seams_running_cn
    end function

  !> Coordination number integrated to rmax.
    function seams_coordination(sys, rmax, bins, type_i, type_j, cn) &
        bind(C, name="seams_coordination")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: sys
      real(c_double), value :: rmax
      integer(c_int), value :: bins, type_i, type_j
      real(c_double), intent(out) :: cn
      integer(c_int) :: seams_coordination
    end function

  !> Hydrogen-bond count. dist_cutoff is angstrom and angle_cutoff is degrees.
    function seams_hbonds(sys, cutoff, oxygen_type, hydrogen_type, dist_cutoff, angle_cutoff, &
        n_bonds) bind(C, name="seams_hbonds")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff, dist_cutoff, angle_cutoff
      integer(c_int), value :: oxygen_type, hydrogen_type
      integer(c_int), intent(out) :: n_bonds
      integer(c_int) :: seams_hbonds
    end function

  !> Stored atom IDs in C frame order.
    function seams_system_ids(sys, ids, n) bind(C, name="seams_system_ids")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: sys
      integer(c_int), intent(out) :: ids(*)
      integer(c_size_t), value :: n
      integer(c_int) :: seams_system_ids
    end function

  !> Selected directed edges; NULL output queries the required capacity.
    function seams_directed_hbonds(sys, cutoff, dist, angle, donors, nd, acceptors, na, hydrogen, &
        exclude, edges, cap, n) bind(C, name="seams_directed_hbonds")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys, donors, acceptors, edges
      real(c_double), value :: cutoff, dist, angle
      integer(c_size_t), value :: nd, na, cap
      integer(c_int), value :: hydrogen, exclude
      integer(c_size_t), intent(out) :: n
      integer(c_int) :: seams_directed_hbonds
    end function

  !> Create an accumulator with fixed lag and origin stride.
    function seams_hbond_tcf_create(max_lag, stride, dt, directed, out) bind(C, name="seams_hbond_tcf_create")
      import :: c_ptr, c_int, c_double, c_size_t
      integer(c_size_t), value :: max_lag, stride
      real(c_double), value :: dt
      integer(c_int), value :: directed
      type(c_ptr), intent(out) :: out
      integer(c_int) :: seams_hbond_tcf_create
    end function

  !> Destroy a lifetime accumulator.
    subroutine seams_hbond_tcf_destroy(tcf) bind(C, name="seams_hbond_tcf_destroy")
      import :: c_ptr
      type(c_ptr), value :: tcf
    end subroutine

  !> Add one frame of donor and acceptor IDs.
    function seams_hbond_tcf_push(tcf, donors, acceptors, n) bind(C, name="seams_hbond_tcf_push")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: tcf, donors, acceptors
      integer(c_size_t), value :: n
      integer(c_int) :: seams_hbond_tcf_push
    end function

  !> Query or copy the sampled curves and number of origin frames per lag.
    function seams_hbond_tcf_curve(tcf, time, intermittent, continuous, origins, cap, n) &
        bind(C, name="seams_hbond_tcf_curve")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: tcf, time, intermittent, continuous, origins
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n
      integer(c_int) :: seams_hbond_tcf_curve
    end function

  !> Fit integrated and single-exponential relaxation times to the accumulated curves.
    function seams_hbond_tcf_fit(tcf, t_start, t_end, tau_c_int, tau_c_exp, tau_s_int, tau_s_exp) &
        bind(C, name="seams_hbond_tcf_fit")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: tcf
      real(c_double), value :: t_start, t_end
      real(c_double), intent(out) :: tau_c_int, tau_c_exp, tau_s_int, tau_s_exp
      integer(c_int) :: seams_hbond_tcf_fit
    end function

  !> Construct certified ordinary periodic Voronoi cells.
    function seams_voronoi_find(sys, seed_radius, out) bind(C, name="seams_voronoi_find")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: sys
      real(c_double), value :: seed_radius
      type(c_ptr), intent(out) :: out
      integer(c_int) :: seams_voronoi_find
    end function

  !> Borrow the result arrays until the result handle is destroyed.
    function seams_voronoi_get_view(cells, view) bind(C, name="seams_voronoi_get_view")
      import :: c_ptr, c_int, seams_voronoi_view
      type(c_ptr), value :: cells
      type(seams_voronoi_view), intent(out) :: view
      integer(c_int) :: seams_voronoi_get_view
    end function

  !> Destroy the result and invalidate its borrowed arrays.
    subroutine seams_voronoi_destroy(cells) bind(C, name="seams_voronoi_destroy")
      import :: c_ptr
      type(c_ptr), value :: cells
    end subroutine

  !> Number density along one cell axis. axis is 0, 1, or 2.
    function seams_density_axis(sys, typ, bins, axis, z, rho, cap, n_out) &
        bind(C, name="seams_density_axis")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys
      integer(c_int), value :: typ, bins, axis
      type(c_ptr), value :: z, rho
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n_out
      integer(c_int) :: seams_density_axis
    end function

  !> Topological fingerprint of the bonded graph.
    function seams_fingerprint(sys, cutoff, typ, k, graph, hops, color_types, out) &
        bind(C, name="seams_fingerprint")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, k, graph, hops, color_types
      type(c_ptr), intent(out) :: out
      integer(c_int) :: seams_fingerprint
    end function

  !> Free a fingerprint. NULL is ignored.
    subroutine seams_fingerprint_destroy(fp) bind(C, name="seams_fingerprint_destroy")
      import :: c_ptr
      type(c_ptr), value :: fp
    end subroutine

  !> Frame key text. A null buffer queries the length without the terminating NUL.
    function seams_fingerprint_key(fp, buf, cap, n_out) bind(C, name="seams_fingerprint_key")
      import :: c_ptr, c_size_t, c_int
      type(c_ptr), value :: fp, buf
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n_out
      integer(c_int) :: seams_fingerprint_key
    end function

  !> Primitive-ring census stored on the fingerprint. counts(k) is size k for a 0-based buffer.
    function seams_fingerprint_rings(fp, counts, counts_len) &
        bind(C, name="seams_fingerprint_rings")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: fp
      integer(c_int), intent(out) :: counts(*)
      integer(c_size_t), value :: counts_len
      integer(c_int) :: seams_fingerprint_rings
    end function

  !> Mutual nearest unlike contacts of a site table.
    function seams_contact_pairs(sys, spec, n_pairs, n_cation, n_anion) &
        bind(C, name="seams_contact_pairs")
      import :: c_ptr, c_char, c_size_t, c_int
      type(c_ptr), value :: sys
      character(kind=c_char), intent(in) :: spec(*)
      integer(c_size_t), intent(out) :: n_pairs
      integer(c_int), intent(out) :: n_cation, n_anion
      integer(c_int) :: seams_contact_pairs
    end function

  !> Largest polar or apolar domain. subset 0 is apolar and 1 is polar.
    function seams_domains(sys, cutoff, spec, subset, n_subset, largest, percolation) &
        bind(C, name="seams_domains")
      import :: c_ptr, c_double, c_char, c_int
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      character(kind=c_char), intent(in) :: spec(*)
      integer(c_int), value :: subset
      integer(c_int), intent(out) :: n_subset, largest
      real(c_double), intent(out) :: percolation
      integer(c_int) :: seams_domains
    end function

  !> Perfect and imperfect prism counts by ring size.
    function seams_prisms(sys, cutoff, typ, perfect, imperfect, len) bind(C, name="seams_prisms")
      import :: c_ptr, c_double, c_int, c_size_t
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ
      integer(c_int), intent(out) :: perfect(*), imperfect(*)
      integer(c_size_t), value :: len
      integer(c_int) :: seams_prisms
    end function

  !> Primitive-ring histogram of a monolayer.
    function seams_monolayer(sys, cutoff, typ, max_depth, sheet_area, counts, counts_len) &
        bind(C, name="seams_monolayer")
      import :: c_ptr, c_double, c_int, c_size_t
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff, sheet_area
      integer(c_int), value :: typ, max_depth
      integer(c_int), intent(out) :: counts(*)
      integer(c_size_t), value :: counts_len
      integer(c_int) :: seams_monolayer
    end function

  !> Number of primitive rings.
    function seams_rings_count(rings) bind(C, name="seams_rings_count")
      import :: c_ptr, c_int
      type(c_ptr), value :: rings
      integer(c_int) :: seams_rings_count
    end function

  !> Atom indices of one ring. index is 0-based. A null buffer queries the length.
    function seams_rings_vertices(rings, index, atoms, cap, n_out) &
        bind(C, name="seams_rings_vertices")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: rings
      integer(c_int), value :: index
      integer(c_int), intent(out) :: atoms(*)
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n_out
      integer(c_int) :: seams_rings_vertices
    end function

  !> Per-atom site kind from a site-table spec.
    function seams_site_table(sys, spec, kinds, len) bind(C, name="seams_site_table")
      import :: c_ptr, c_char, c_int, c_size_t
      type(c_ptr), value :: sys
      character(kind=c_char), intent(in) :: spec(*)
      integer(c_int), intent(out) :: kinds(*)
      integer(c_size_t), value :: len
      integer(c_int) :: seams_site_table
    end function

    !> ABI number compiled into this library. It is 1.
    function seams_abi() bind(C, name="seams_abi")
      import :: c_int
      integer(c_int) :: seams_abi
    end function

    !> Packed release number, (major << 16) | (minor << 8) | patch.
    function seams_version() bind(C, name="seams_version")
      import :: c_int
      integer(c_int) :: seams_version
    end function

    !> Major version.
    function seams_version_major() bind(C, name="seams_version_major")
      import :: c_int
      integer(c_int) :: seams_version_major
    end function

    !> Minor version.
    function seams_version_minor() bind(C, name="seams_version_minor")
      import :: c_int
      integer(c_int) :: seams_version_minor
    end function

    !> Patch version.
    function seams_version_patch() bind(C, name="seams_version_patch")
      import :: c_int
      integer(c_int) :: seams_version_patch
    end function

    !> Short name of a status code. The pointer is static.
    function seams_status_string(status) bind(C, name="seams_status_string")
      import :: c_int, c_ptr
      integer(c_int), value :: status
      type(c_ptr) :: seams_status_string
    end function

    !> Name of a CHILL label. Unknown codes return "unknown".
    function seams_label_name(label) bind(C, name="seams_label_name")
      import :: c_int, c_ptr
      integer(c_int), value :: label
      type(c_ptr) :: seams_label_name
    end function

    !> Name of a ring-symmetry code.
    function seams_ring_symmetry_name(symmetry) bind(C, name="seams_ring_symmetry_name")
      import :: c_int, c_ptr
      integer(c_int), value :: symmetry
      type(c_ptr) :: seams_ring_symmetry_name
    end function

    !> Store points and a cell. n and box_len are size_t. box_len must be 9.
    function seams_system_set_atoms(sys, xyz, n, box9, box_len, types, ids) &
        bind(C, name="seams_system_set_atoms")
      import :: c_ptr, c_double, c_size_t, c_int
      type(c_ptr), value :: sys
      real(c_double), intent(in) :: xyz(*)
      integer(c_size_t), value :: n
      real(c_double), intent(in) :: box9(*)
      integer(c_size_t), value :: box_len
      type(c_ptr), value :: types, ids
      integer(c_int) :: seams_system_set_atoms
    end function

    !> Number of frames in a trajectory path.
    function seams_path_nframes(path, nframes) bind(C, name="seams_path_nframes")
      import :: c_char, c_size_t, c_int
      character(kind=c_char), intent(in) :: path(*)
      integer(c_size_t), intent(out) :: nframes
      integer(c_int) :: seams_path_nframes
    end function

    !> Number of neighbour rows.
    function seams_neighbours_count(nb) bind(C, name="seams_neighbours_count")
      import :: c_ptr, c_int
      type(c_ptr), value :: nb
      integer(c_int) :: seams_neighbours_count
    end function

    !> Copy the neighbour CSR into caller buffers. A null buffer queries the length.
    function seams_neighbours_copy(nb, offsets, offsets_cap, n_offsets, cols, cols_cap, nnz) &
        bind(C, name="seams_neighbours_copy")
      import :: c_ptr, c_size_t, c_int
      type(c_ptr), value :: nb, offsets, cols
      integer(c_size_t), value :: offsets_cap, cols_cap
      integer(c_size_t), intent(out) :: n_offsets, nnz
      integer(c_int) :: seams_neighbours_copy
    end function

    !> Local q_l and, on request, its neighbour average.
    function seams_ql(sys, cutoff, typ, order_l, graph, ql, ql_len, qlbar, qlbar_len) &
        bind(C, name="seams_ql")
      import :: c_ptr, c_double, c_int, c_size_t
      type(c_ptr), value :: sys, ql, qlbar
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, order_l, graph
      integer(c_size_t), value :: ql_len, qlbar_len
      integer(c_int) :: seams_ql
    end function

    !> Lechner-Dellago q6-bar and the ice count above ice_cut.
    function seams_q6bar(sys, cutoff, typ, ice_cut, q6bar, q6bar_len, mean, median, n_ice) &
        bind(C, name="seams_q6bar")
      import :: c_ptr, c_double, c_int, c_size_t
      type(c_ptr), value :: sys, q6bar, mean, median, n_ice
      real(c_double), value :: cutoff, ice_cut
      integer(c_int), value :: typ
      integer(c_size_t), value :: q6bar_len
      integer(c_int) :: seams_q6bar
    end function

    !> SOAP power spectrum of every atom. With a null `values` the call returns
    !! only `dim_out`, the entries of one atom. `jacobian` needs a libseams built
    !! with rgdesc and is null otherwise.
    function seams_soap_spectrum(sys, n_max, l_max, cutoff, sigma, values, values_cap, &
        jacobian, jacobian_cap, dim_out) bind(C, name="seams_soap_spectrum")
      import :: c_ptr, c_double, c_int, c_size_t
      type(c_ptr), value :: sys, values, jacobian
      integer(c_int), value :: n_max, l_max
      real(c_double), value :: cutoff, sigma
      integer(c_size_t), value :: values_cap, jacobian_cap
      integer(c_size_t), intent(out) :: dim_out
      integer(c_int) :: seams_soap_spectrum
    end function

    !> The spectra of `seams_soap_spectrum` on the route `SEAMS_SOAP_COMPONENT`
    !! or `SEAMS_SOAP_ANGLE`. `SEAMS_SOAP_PROCESS` leaves the choice to the
    !! environment variable `SEAMS_SOAP`, and is the only route of rgdesc.
    function seams_soap_spectrum_route(sys, n_max, l_max, cutoff, sigma, route, values, &
        values_cap, jacobian, jacobian_cap, dim_out) bind(C, name="seams_soap_spectrum_route")
      import :: c_ptr, c_double, c_int, c_size_t
      type(c_ptr), value :: sys, values, jacobian
      integer(c_int), value :: n_max, l_max, route
      real(c_double), value :: cutoff, sigma
      integer(c_size_t), value :: values_cap, jacobian_cap
      integer(c_size_t), intent(out) :: dim_out
      integer(c_int) :: seams_soap_spectrum_route
    end function

    !> Size and symmetry of each ring. Either pointer may be c_null_ptr, not both.
    function seams_rings_labels(rings, sizes, symmetry) bind(C, name="seams_rings_labels")
      import :: c_ptr, c_int
      type(c_ptr), value :: rings, sizes, symmetry
      integer(c_int) :: seams_rings_labels
    end function

    !> Per-atom cage code. len is at least the frame count stored on the handle.
    function seams_cages_labels(cages, per_atom, len) bind(C, name="seams_cages_labels")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: cages
      integer(c_int), intent(out) :: per_atom(*)
      integer(c_size_t), value :: len
      integer(c_int) :: seams_cages_labels
    end function

    !> Per-atom ice shell label. A non-positive shell_rmsd selects the library ceiling.
    function seams_system_symmetry(sys, shell_rmsd, labels, labels_len) &
        bind(C, name="seams_system_symmetry")
      import :: c_ptr, c_double, c_int, c_size_t
      type(c_ptr), value :: sys
      real(c_double), value :: shell_rmsd
      integer(c_int), intent(out) :: labels(*)
      integer(c_size_t), value :: labels_len
      integer(c_int) :: seams_system_symmetry
    end function

    !> Planar ice front. ice(i) nonzero means atom i is ice.
    function seams_brine_analyse(sys, ice, n_ice, water_type, ion_type, n_bins, axis, out) &
        bind(C, name="seams_brine_analyse")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: sys
      integer(c_int), intent(in) :: ice(*)
      integer(c_size_t), value :: n_ice
      integer(c_int), value :: water_type, ion_type, n_bins, axis
      type(c_ptr), intent(out) :: out
      integer(c_int) :: seams_brine_analyse
    end function

    !> Free a brine-front handle. NULL is ignored.
    subroutine seams_brine_destroy(front) bind(C, name="seams_brine_destroy")
      import :: c_ptr
      type(c_ptr), value :: front
    end subroutine

    !> The two planar crossings of the ice slab. Lengths are angstrom.
    function seams_brine_fronts(front, z_enter, z_exit, thickness, found) &
        bind(C, name="seams_brine_fronts")
      import :: c_ptr, c_int
      type(c_ptr), value :: front, z_enter, z_exit, thickness, found
      integer(c_int) :: seams_brine_fronts
    end function

    !> Molal rejection coefficient k = c_ice / c_liquid.
    function seams_brine_rejection(front, c_ice, c_liquid, k, defined) &
        bind(C, name="seams_brine_rejection")
      import :: c_ptr, c_int
      type(c_ptr), value :: front, c_ice, c_liquid, k, defined
      integer(c_int) :: seams_brine_rejection
    end function

    !> Concentration profile. A null column is skipped. cap is the capacity of each column.
    function seams_brine_profile(front, z_mid, molality, ice_fraction, cap, n_out) &
        bind(C, name="seams_brine_profile")
      import :: c_ptr, c_size_t, c_int
      type(c_ptr), value :: front, z_mid, molality, ice_fraction
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n_out
      integer(c_int) :: seams_brine_profile
    end function

    !> Brine pockets trapped in the ice, excluding the liquid reservoir.
    function seams_brine_pockets(front, n_pockets, reservoir_waters) &
        bind(C, name="seams_brine_pockets")
      import :: c_ptr, c_int
      type(c_ptr), value :: front, n_pockets, reservoir_waters
      integer(c_int) :: seams_brine_pockets
    end function

    !> Local key of one atom. Same buffer rule as seams_fingerprint_key.
    function seams_fingerprint_atom(fp, index, buf, cap, n_out) &
        bind(C, name="seams_fingerprint_atom")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: fp, buf
      integer(c_int), value :: index
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n_out
      integer(c_int) :: seams_fingerprint_atom
    end function


  !> Copy the stored coordinates out.
    function seams_system_positions(sys, xyz, len) bind(C, name="seams_system_positions")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: sys, xyz
      integer(c_size_t), value :: len
      integer(c_int) :: seams_system_positions
    end function

  !> Copy the stored atom types out.
    function seams_system_types(sys, types, len) bind(C, name="seams_system_types")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: sys, types
      integer(c_size_t), value :: len
      integer(c_int) :: seams_system_types
    end function

  !> Copy the stored cell out as nine LAMMPS numbers.
    function seams_system_box(sys, box9, box_len) bind(C, name="seams_system_box")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: sys, box9
      integer(c_size_t), value :: box_len
      integer(c_int) :: seams_system_box
    end function

  !> Copy the stored molecule ids out.
    function seams_mols(sys, mols, len) bind(C, name="seams_mols")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: sys, mols
      integer(c_size_t), value :: len
      integer(c_int) :: seams_mols
    end function

  !> Replace the stored molecule ids on a loaded frame.
    function seams_set_mols(sys, mols, len) bind(C, name="seams_set_mols")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: sys, mols
      integer(c_size_t), value :: len
      integer(c_int) :: seams_set_mols
    end function

  !> Overwrite the coordinates, and optionally the cell, of the stored frame.
    function seams_system_set_positions(sys, xyz, n, box9, box_len) &
        bind(C, name="seams_system_set_positions")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: sys, xyz
      integer(c_size_t), value :: n
      type(c_ptr), value :: box9
      integer(c_size_t), value :: box_len
      integer(c_int) :: seams_system_set_positions
    end function

  !> Trade memory for a single pass in seams_system_set_positions().
    function seams_system_stage_positions(sys, enable) bind(C, name="seams_system_stage_positions")
      import :: c_ptr, c_int
      type(c_ptr), value :: sys
      integer(c_int), value :: enable
      integer(c_int) :: seams_system_stage_positions
    end function

  !> Store a heavy-atom cloud and a separate hydrogen cloud.
    function seams_system_set_hydrogen_frame(sys, heavy_xyz, n_heavy, heavy_types, heavy_ids, &
        heavy_mols, hydrogen_xyz, n_hydrogen, hydrogen_types, hydrogen_ids, hydrogen_mols, box9, &
        box_len) &
        bind(C, name="seams_system_set_hydrogen_frame")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: sys, heavy_xyz
      integer(c_size_t), value :: n_heavy
      type(c_ptr), value :: heavy_types, heavy_ids, heavy_mols, hydrogen_xyz
      integer(c_size_t), value :: n_hydrogen
      type(c_ptr), value :: hydrogen_types, hydrogen_ids, hydrogen_mols, box9
      integer(c_size_t), value :: box_len
      integer(c_int) :: seams_system_set_hydrogen_frame
    end function

  !> Errington-Debenedetti tetrahedral order for arbitrary selections.
    function seams_tetrahedral_order(sys, centres, n_centres, partners, n_partners, convention, &
        cutoff, q, q_len) &
        bind(C, name="seams_tetrahedral_order")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys, centres
      integer(c_size_t), value :: n_centres
      type(c_ptr), value :: partners
      integer(c_size_t), value :: n_partners
      integer(c_int), value :: convention
      real(c_double), value :: cutoff
      type(c_ptr), value :: q
      integer(c_size_t), value :: q_len
      integer(c_int) :: seams_tetrahedral_order
    end function

  !> Local Structure Index for arbitrary selections.
    function seams_lsi(sys, centres, n_centres, partners, n_partners, cutoff, lsi, lsi_len) &
        bind(C, name="seams_lsi")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys, centres
      integer(c_size_t), value :: n_centres
      type(c_ptr), value :: partners
      integer(c_size_t), value :: n_partners
      real(c_double), value :: cutoff
      type(c_ptr), value :: lsi
      integer(c_size_t), value :: lsi_len
      integer(c_int) :: seams_lsi
    end function

  !> Intact periodic centres of mass or geometry for molecules in a frame.
    function seams_molecule_centres(sys, mols, mols_len, masses, masses_len, mol_ids_out, &
        centres_out, cap, n_mols) &
        bind(C, name="seams_molecule_centres")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: sys, mols
      integer(c_size_t), value :: mols_len
      type(c_ptr), value :: masses
      integer(c_size_t), value :: masses_len
      type(c_ptr), value :: mol_ids_out, centres_out
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n_mols
      integer(c_int) :: seams_molecule_centres
    end function

  !> Generic per-molecule dipole or geometric orientation vectors.
    function seams_molecule_dipoles(sys, mols, mols_len, charges, charges_len, mol_ids_out, &
        dipoles, unit_vectors, cap, n_mols) &
        bind(C, name="seams_molecule_dipoles")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: sys, mols
      integer(c_size_t), value :: mols_len
      type(c_ptr), value :: charges
      integer(c_size_t), value :: charges_len
      type(c_ptr), value :: mol_ids_out, dipoles, unit_vectors
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n_mols
      integer(c_int) :: seams_molecule_dipoles
    end function

  !> Water orientation vectors: O to H-midpoint and H-to-H under PBC.
    function seams_water_vectors(sys, oxygen_type, hydrogen_type, mol_ids, oh_mid, bisector, hh, &
        hh_unit, cap, n_waters) &
        bind(C, name="seams_water_vectors")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: sys
      integer(c_int), value :: oxygen_type, hydrogen_type
      type(c_ptr), value :: mol_ids, oh_mid, bisector, hh, hh_unit
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n_waters
      integer(c_int) :: seams_water_vectors
    end function

  !> Project molecular vectors onto an axis for P1 and P2 order parameters.
    function seams_orientation_order(vectors, n_vectors, axis, cos_theta, p2, cap, mean_p1, mean_p2) &
        bind(C, name="seams_orientation_order")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: vectors
      integer(c_size_t), value :: n_vectors
      type(c_ptr), value :: axis, cos_theta, p2
      integer(c_size_t), value :: cap
      real(c_double), intent(out) :: mean_p1, mean_p2
      integer(c_int) :: seams_orientation_order
    end function

  !> Number and mass density along a cell axis or a Cartesian direction.
    function seams_density_fractional(sys, typ, bins, axis, direction, direction_len, origin, &
        masses, masses_len, coordinate, number_density, mass_density, bin_volume, cap, n_out) &
        bind(C, name="seams_density_fractional")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys
      integer(c_int), value :: typ, bins, axis
      type(c_ptr), value :: direction
      integer(c_size_t), value :: direction_len
      real(c_double), value :: origin
      type(c_ptr), value :: masses
      integer(c_size_t), value :: masses_len
      type(c_ptr), value :: coordinate, number_density, mass_density, bin_volume
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n_out
      integer(c_int) :: seams_density_fractional
    end function

  !> Pore axis and centre, supplied or taken from the framework.
    function seams_pore_frame(sys, framework_type, axis, direction, direction_len, centre_frac, &
        centre_len, axis_out, centre_out, centre_frac_out, axis_index) &
        bind(C, name="seams_pore_frame")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: sys
      integer(c_int), value :: framework_type, axis
      type(c_ptr), value :: direction
      integer(c_size_t), value :: direction_len
      type(c_ptr), value :: centre_frac
      integer(c_size_t), value :: centre_len
      type(c_ptr), value :: axis_out, centre_out, centre_frac_out
      integer(c_int), intent(out) :: axis_index
      integer(c_int) :: seams_pore_frame
    end function

  !> Radial, azimuthal, and axial densities about a pore axis.
    function seams_pore_profiles(sys, typ, radial_bins, azimuthal_bins, axial_bins, r_max, axis, &
        direction, direction_len, centre_frac, centre_len, framework_type, origin, masses, &
        masses_len, radius, radial_number, radial_mass, radial_volume, radial_cap, n_radial, &
        theta, azimuthal_number, azimuthal_mass, azimuthal_volume, azimuthal_cap, n_azimuthal, &
        axial, axial_number, axial_mass, axial_volume, axial_cap, n_axial) &
        bind(C, name="seams_pore_profiles")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys
      integer(c_int), value :: typ, radial_bins, azimuthal_bins, axial_bins
      real(c_double), value :: r_max
      integer(c_int), value :: axis
      type(c_ptr), value :: direction
      integer(c_size_t), value :: direction_len
      type(c_ptr), value :: centre_frac
      integer(c_size_t), value :: centre_len
      integer(c_int), value :: framework_type
      real(c_double), value :: origin
      type(c_ptr), value :: masses
      integer(c_size_t), value :: masses_len
      type(c_ptr), value :: radius, radial_number, radial_mass, radial_volume
      integer(c_size_t), value :: radial_cap
      integer(c_size_t), intent(out) :: n_radial
      type(c_ptr), value :: theta, azimuthal_number, azimuthal_mass, azimuthal_volume
      integer(c_size_t), value :: azimuthal_cap
      integer(c_size_t), intent(out) :: n_azimuthal
      type(c_ptr), value :: axial, axial_number, axial_mass, axial_volume
      integer(c_size_t), value :: axial_cap
      integer(c_size_t), intent(out) :: n_axial
      integer(c_int) :: seams_pore_profiles
    end function

  !> Nearest framework site and contact counts for each guest.
    function seams_host_guest(sys, guest_type, framework_type, cutoff, guest_index, &
        nearest_index, nearest_type, nearest_distance, guest_cap, n_guest, framework_types, &
        type_cap, n_types, contact_counts, contact_cap) &
        bind(C, name="seams_host_guest")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys
      integer(c_int), value :: guest_type, framework_type
      real(c_double), value :: cutoff
      type(c_ptr), value :: guest_index, nearest_index, nearest_type, nearest_distance
      integer(c_size_t), value :: guest_cap
      integer(c_size_t), intent(out) :: n_guest
      type(c_ptr), value :: framework_types
      integer(c_size_t), value :: type_cap
      integer(c_size_t), intent(out) :: n_types
      type(c_ptr), value :: contact_counts
      integer(c_size_t), value :: contact_cap
      integer(c_int) :: seams_host_guest
    end function

  !> Absolute projected area of the primitive rings.
    function seams_coverage(sys, cutoff, typ, max_depth, xy, xz, yz) bind(C, name="seams_coverage")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, max_depth
      real(c_double), intent(out) :: xy, xz, yz
      integer(c_int) :: seams_coverage
    end function

  !> Hydrogen-bond edges for one frame.
    function seams_hbond_edges(sys, cutoff, oxygen_type, hydrogen_type, dist_cutoff, &
        angle_cutoff, fields, edges, cap, n_out) &
        bind(C, name="seams_hbond_edges")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: oxygen_type, hydrogen_type
      real(c_double), value :: dist_cutoff, angle_cutoff
      integer(c_int), value :: fields
      type(c_ptr), value :: edges
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n_out
      integer(c_int) :: seams_hbond_edges
    end function

  !> Closed cages of one ring census with an explicit face-edge window.
    function seams_signature_cages_edge(sys, cutoff, typ, graph, spec, edge, n_cages, n_atoms) &
        bind(C, name="seams_signature_cages_edge")
      import :: c_ptr, c_int, c_double, c_char, c_size_t
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, graph
      character(kind=c_char), intent(in) :: spec(*), edge(*)
      integer(c_size_t), intent(out) :: n_cages, n_atoms
      integer(c_int) :: seams_signature_cages_edge
    end function

  !> Build the radical (power) tessellation of a fully periodic frame, one radius per site.
    function seams_voronoi_find_radical(sys, radii, n_radii, seed_radius, out) &
        bind(C, name="seams_voronoi_find_radical")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys, radii
      integer(c_size_t), value :: n_radii
      real(c_double), value :: seed_radius
      type(c_ptr), intent(out) :: out
      integer(c_int) :: seams_voronoi_find_radical
    end function

  !> Periodic-axis winding and contractibility of every ring.
    function seams_rings_winding(rings, axis, axis_winding, axis_winding_len, contractible, &
        contractible_len) &
        bind(C, name="seams_rings_winding")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: rings
      integer(c_int), value :: axis
      type(c_ptr), value :: axis_winding
      integer(c_size_t), value :: axis_winding_len
      type(c_ptr), value :: contractible
      integer(c_size_t), value :: contractible_len
      integer(c_int) :: seams_rings_winding
    end function

  !> Chordless cycles of one size.
    function seams_rings_chordless(nb, size, rings, rings_len, n_rings, per_atom, per_atom_len) &
        bind(C, name="seams_rings_chordless")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: nb
      integer(c_int), value :: size
      type(c_ptr), value :: rings
      integer(c_size_t), value :: rings_len
      integer(c_size_t), intent(out) :: n_rings
      type(c_ptr), value :: per_atom
      integer(c_size_t), value :: per_atom_len
      integer(c_int) :: seams_rings_chordless
    end function

  !> Count primitive rings by size into a buffer of known length.
    function seams_rings_histogram_n(rings, counts, counts_len) &
        bind(C, name="seams_rings_histogram_n")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: rings, counts
      integer(c_size_t), value :: counts_len
      integer(c_int) :: seams_rings_histogram_n
    end function

  !> Size and symmetry of each ring into buffers of known length.
    function seams_rings_labels_n(rings, sizes, sizes_len, symmetry, symmetry_len) &
        bind(C, name="seams_rings_labels_n")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: rings, sizes
      integer(c_size_t), value :: sizes_len
      type(c_ptr), value :: symmetry
      integer(c_size_t), value :: symmetry_len
      integer(c_int) :: seams_rings_labels_n
    end function

  !> Local q4 and q6 on the cutoff shell into buffers of known length.
    function seams_q4q6_n(sys, cutoff, typ, q4, q4_len, q6, q6_len) bind(C, name="seams_q4q6_n")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ
      type(c_ptr), value :: q4
      integer(c_size_t), value :: q4_len
      type(c_ptr), value :: q6
      integer(c_size_t), value :: q6_len
      integer(c_int) :: seams_q4q6_n
    end function

  !> CHILL+ labels into a buffer of known length.
    function seams_chill_plus_n(sys, cutoff, typ, graph, rule, labels, labels_len, counts9) &
        bind(C, name="seams_chill_plus_n")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, graph, rule
      type(c_ptr), value :: labels
      integer(c_size_t), value :: labels_len
      type(c_ptr), value :: counts9
      integer(c_int) :: seams_chill_plus_n
    end function

  !> Create a streaming multi-origin MSD accumulator with axial/lateral split.
    function seams_msd_create(natoms, max_lag, origin_stride, dt, axis, out) &
        bind(C, name="seams_msd_create")
      import :: c_ptr, c_int, c_double, c_size_t
      integer(c_size_t), value :: natoms, max_lag, origin_stride
      real(c_double), value :: dt
      type(c_ptr), value :: axis
      type(c_ptr), intent(out) :: out
      integer(c_int) :: seams_msd_create
    end function

  !> Free an MSD accumulator.
    subroutine seams_msd_destroy(msd) bind(C, name="seams_msd_destroy")
      import :: c_ptr
      type(c_ptr), value :: msd
    end subroutine

  !> Push one frame into a streaming MSD accumulator.
    function seams_msd_push(msd, xyz, natoms, box9, box_len) bind(C, name="seams_msd_push")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: msd, xyz
      integer(c_size_t), value :: natoms
      type(c_ptr), value :: box9
      integer(c_size_t), value :: box_len
      integer(c_int) :: seams_msd_push
    end function

  !> Read accumulated lag times and total, axial, and lateral MSD curves.
    function seams_msd_curve(msd, lag_time, total, axial, lateral, n_origins, cap, n_lags) &
        bind(C, name="seams_msd_curve")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: msd, lag_time, total, axial, lateral, n_origins
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n_lags
      integer(c_int) :: seams_msd_curve
    end function

  !> Linear Einstein diffusion fit on an MSD accumulator.
    function seams_msd_fit(msd, t_start, t_end, d_total, d_axial, d_lateral, alpha) &
        bind(C, name="seams_msd_fit")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: msd
      real(c_double), value :: t_start, t_end
      real(c_double), intent(out) :: d_total, d_axial, d_lateral, alpha
      integer(c_int) :: seams_msd_fit
    end function

  !> Create a streaming orientational correlation accumulator for C1 and C2.
    function seams_reorient_create(n_vectors, max_lag, origin_stride, dt, out) &
        bind(C, name="seams_reorient_create")
      import :: c_ptr, c_int, c_double, c_size_t
      integer(c_size_t), value :: n_vectors, max_lag, origin_stride
      real(c_double), value :: dt
      type(c_ptr), intent(out) :: out
      integer(c_int) :: seams_reorient_create
    end function

  !> Free a reorientation accumulator.
    subroutine seams_reorient_destroy(reorient) bind(C, name="seams_reorient_destroy")
      import :: c_ptr
      type(c_ptr), value :: reorient
    end subroutine

  !> Push one frame of molecular 3-vectors into a reorientation accumulator.
    function seams_reorient_push(reorient, vectors, n_vectors) bind(C, name="seams_reorient_push")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: reorient, vectors
      integer(c_size_t), value :: n_vectors
      integer(c_int) :: seams_reorient_push
    end function

  !> Read accumulated C1(t) = <P1(u(0).u(t))> and C2(t) = <P2(u(0).u(t))>.
    function seams_reorient_curve(reorient, lag_time, c1, c2, n_origins, cap, n_lags) &
        bind(C, name="seams_reorient_curve")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: reorient, lag_time, c1, c2, n_origins
      integer(c_size_t), value :: cap
      integer(c_size_t), intent(out) :: n_lags
      integer(c_int) :: seams_reorient_curve
    end function

  !> Integrated and single-exponential reorientation times tau_1 and tau_2.
    function seams_reorient_fit(reorient, t_start, t_end, tau1_int, tau1_exp, tau2_int, tau2_exp) &
        bind(C, name="seams_reorient_fit")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: reorient
      real(c_double), value :: t_start, t_end
      real(c_double), intent(out) :: tau1_int, tau1_exp, tau2_int, tau2_exp
      integer(c_int) :: seams_reorient_fit
    end function

  !> Unwrap periodic coordinates across consecutive frames.
    function seams_traj_unwrap_positions(xyz, nframes, natoms, boxes, nboxes, unwrapped, &
        unwrapped_len) &
        bind(C, name="seams_traj_unwrap_positions")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: xyz
      integer(c_size_t), value :: nframes, natoms
      type(c_ptr), value :: boxes
      integer(c_size_t), value :: nboxes
      type(c_ptr), value :: unwrapped
      integer(c_size_t), value :: unwrapped_len
      integer(c_int) :: seams_traj_unwrap_positions
    end function

  !> Assemble per-molecule centres and unwrap them across frames.
    function seams_traj_unwrap_centres(xyz, nframes, natoms, boxes, nboxes, mols, mols_len, &
        masses, masses_len, mol_ids_out, mol_ids_cap, centres_out, centres_len, n_mols) &
        bind(C, name="seams_traj_unwrap_centres")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: xyz
      integer(c_size_t), value :: nframes, natoms
      type(c_ptr), value :: boxes
      integer(c_size_t), value :: nboxes
      type(c_ptr), value :: mols
      integer(c_size_t), value :: mols_len
      type(c_ptr), value :: masses
      integer(c_size_t), value :: masses_len
      type(c_ptr), value :: mol_ids_out
      integer(c_size_t), value :: mol_ids_cap
      type(c_ptr), value :: centres_out
      integer(c_size_t), value :: centres_len
      integer(c_size_t), intent(out) :: n_mols
      integer(c_int) :: seams_traj_unwrap_centres
    end function

  !> PLUMED RATIONAL switching function with a C2 taper to zero.
    function seams_switch_rational(r, r0, d0, n, m, d_on, d_max, s, dsdr) &
        bind(C, name="seams_switch_rational")
      import :: c_ptr, c_int, c_double
      real(c_double), value :: r, r0, d0
      integer(c_int), value :: n, m
      real(c_double), value :: d_on, d_max
      real(c_double), intent(out) :: s
      type(c_ptr), value :: dsdr
      integer(c_int) :: seams_switch_rational
    end function

  !> Create a smooth collective-variable workspace.
    function seams_cv_create(r0, d0, n, m, d_on, d_max, max_ring, out) &
        bind(C, name="seams_cv_create")
      import :: c_ptr, c_int, c_double
      real(c_double), value :: r0, d0
      integer(c_int), value :: n, m
      real(c_double), value :: d_on, d_max
      integer(c_int), value :: max_ring
      type(c_ptr), intent(out) :: out
      integer(c_int) :: seams_cv_create
    end function

  !> Free a collective-variable workspace.
    subroutine seams_cv_destroy(cv) bind(C, name="seams_cv_destroy")
      import :: c_ptr
      type(c_ptr), value :: cv
    end subroutine

  !> List the graph and fix the candidate rings for the next frames.
    function seams_cv_rebuild(cv, sys, typ, atoms, n_atoms, skin) bind(C, name="seams_cv_rebuild")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: cv, sys
      integer(c_int), value :: typ
      type(c_ptr), value :: atoms
      integer(c_size_t), value :: n_atoms
      real(c_double), value :: skin
      integer(c_int) :: seams_cv_rebuild
    end function

  !> Whether a frame needs seams_cv_rebuild() before the next value.
    function seams_cv_needs_rebuild(cv, sys, stale) bind(C, name="seams_cv_needs_rebuild")
      import :: c_ptr, c_int
      type(c_ptr), value :: cv, sys
      integer(c_int), intent(out) :: stale
      integer(c_int) :: seams_cv_needs_rebuild
    end function

  !> Sizes of the fixed topology.
    function seams_cv_topology(cv, n_edges, n_rings, n_pairs) bind(C, name="seams_cv_topology")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: cv
      integer(c_size_t), intent(out) :: n_edges, n_rings, n_pairs
      integer(c_int) :: seams_cv_topology
    end function

  !> Value and gradient of one collective variable.
    function seams_cv_value(cv, sys, kind, arg, value, grad, grad_len) &
        bind(C, name="seams_cv_value")
      import :: c_ptr, c_int, c_double, c_size_t
      type(c_ptr), value :: cv, sys
      integer(c_int), value :: kind, arg
      real(c_double), intent(out) :: value
      type(c_ptr), value :: grad
      integer(c_size_t), value :: grad_len
      integer(c_int) :: seams_cv_value
    end function

  !> Soft indicator of every state, with gradients on request.
    function seams_cv_states(cv, sys, chi, chi_len, n_states, grad, grad_len) &
        bind(C, name="seams_cv_states")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: cv, sys, chi
      integer(c_size_t), value :: chi_len
      integer(c_size_t), intent(out) :: n_states
      type(c_ptr), value :: grad
      integer(c_size_t), value :: grad_len
      integer(c_int) :: seams_cv_states
    end function

  !> Add a soft threshold factor to a state.
    function seams_cv_state_clause(cv, state, kind, arg, threshold, width, above) &
        bind(C, name="seams_cv_state_clause")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: cv
      integer(c_int), value :: state, kind, arg
      real(c_double), value :: threshold, width
      integer(c_int), value :: above
      integer(c_int) :: seams_cv_state_clause
    end function

  !> Run CHILL+, ring census, and H-bonds on raw and quenched frames.
    function seams_quenched_analysis(sys, callback, user_data, cutoff, typ, graph, max_depth, &
        oxygen_type, hydrogen_type, dist_cutoff, angle_cutoff, raw_labels, raw_labels_len, &
        quenched_labels, quenched_labels_len, counts_raw, counts_quenched, rings_raw, &
        rings_quenched, ring_counts_len, hbond_raw, hbond_quenched, hbond_edge_delta, &
        ring_count_delta, class_change_count) &
        bind(C, name="seams_quenched_analysis")
      import :: c_ptr, c_funptr, c_int, c_double, c_size_t
      type(c_ptr), value :: sys
      type(c_funptr), value :: callback
      type(c_ptr), value :: user_data
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, graph, max_depth, oxygen_type, hydrogen_type
      real(c_double), value :: dist_cutoff, angle_cutoff
      type(c_ptr), value :: raw_labels
      integer(c_size_t), value :: raw_labels_len
      type(c_ptr), value :: quenched_labels
      integer(c_size_t), value :: quenched_labels_len
      type(c_ptr), value :: counts_raw, counts_quenched, rings_raw, rings_quenched
      integer(c_size_t), value :: ring_counts_len
      integer(c_int), intent(out) :: hbond_raw, hbond_quenched, hbond_edge_delta, &
          ring_count_delta, class_change_count
      integer(c_int) :: seams_quenched_analysis
    end function

  !> Primitive rings from an explicit caller-supplied CSR graph.
    function seams_rings_from_csr(offsets, offsets_len, columns, columns_len, max_depth, &
        geometry, out) &
        bind(C, name="seams_rings_from_csr")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: offsets
      integer(c_size_t), value :: offsets_len
      type(c_ptr), value :: columns
      integer(c_size_t), value :: columns_len
      integer(c_int), value :: max_depth
      type(c_ptr), value :: geometry
      type(c_ptr), intent(out) :: out
      integer(c_int) :: seams_rings_from_csr
    end function

  !> Hexagonal and double-diamond cages of one species.
    function seams_cages_find(sys, cutoff, typ, graph, k, complete, out) bind(C, name="seams_cages_find")
      import :: c_ptr, c_int, c_double
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, graph, k, complete
      type(c_ptr), intent(out) :: out
      integer(c_int) :: seams_cages_find
    end function

  !> Closed cages whose ring census matches a signature.
    function seams_cages_signature(sys, cutoff, typ, graph, spec, n_cages, n_atoms) &
        bind(C, name="seams_cages_signature")
      import :: c_ptr, c_int, c_double, c_char, c_size_t
      type(c_ptr), value :: sys
      real(c_double), value :: cutoff
      integer(c_int), value :: typ, graph
      character(kind=c_char), intent(in) :: spec(*)
      integer(c_size_t), intent(out) :: n_cages, n_atoms
      integer(c_int) :: seams_cages_signature
    end function

  !> Number of points in the frame, with a status.
    function seams_system_natoms(sys, n) bind(C, name="seams_system_natoms")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: sys
      integer(c_size_t), intent(out) :: n
      integer(c_int) :: seams_system_natoms
    end function

  !> Number of neighbour rows, with a status.
    function seams_neighbours_nrows(nb, n) bind(C, name="seams_neighbours_nrows")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: nb
      integer(c_size_t), intent(out) :: n
      integer(c_int) :: seams_neighbours_nrows
    end function

  !> Number of primitive rings, with a status.
    function seams_rings_nrings(rings, n) bind(C, name="seams_rings_nrings")
      import :: c_ptr, c_int, c_size_t
      type(c_ptr), value :: rings
      integer(c_size_t), intent(out) :: n
      integer(c_int) :: seams_rings_nrings
    end function

  !> Detail of the last failing call on this thread.
    function seams_last_error_message() bind(C, name="seams_last_error_message")
      import :: c_ptr
      type(c_ptr) :: seams_last_error_message
    end function
  end interface

contains

  !> Copy a Fortran string into a NUL-terminated C buffer.
  function c_chars(text) result(buf)
    character(len=*), intent(in) :: text
    character(kind=c_char), allocatable :: buf(:)
    integer :: i, n
    n = len_trim(text)
    allocate(buf(n + 1))
    do i = 1, n
      buf(i) = text(i:i)
    end do
    buf(n + 1) = c_null_char
  end function

  !> Read one frame. path is a Fortran string.
  function read_frame(sys, path, frame, type_filter) result(code)
    type(c_ptr), value :: sys
    character(len=*), intent(in) :: path
    integer, intent(in) :: frame, type_filter
    integer(c_int) :: code
    character(kind=c_char), allocatable :: text(:)
    text = c_chars(path)
    code = seams_system_read(sys, text, int(frame, c_int), int(type_filter, c_int))
  end function

  !> Count cages of spec on the cutoff graph at 3.5 angstrom.
  function signature_count(sys, spec, n_cages, n_atoms) result(code)
    type(c_ptr), value :: sys
    character(len=*), intent(in) :: spec
    integer(c_size_t), intent(out) :: n_cages, n_atoms
    integer(c_int) :: code
    character(kind=c_char), allocatable :: text(:)
    text = c_chars(spec)
    code = seams_signature_cages(sys, 3.5d0, 0, SEAMS_GRAPH_CUTOFF, text, n_cages, n_atoms)
  end function

  !> Per-atom site kinds for spec.
  function site_kinds(sys, spec, kinds, n) result(code)
    type(c_ptr), value :: sys
    character(len=*), intent(in) :: spec
    integer(c_int), intent(out) :: kinds(*)
    integer(c_size_t), value :: n
    integer(c_int) :: code
    character(kind=c_char), allocatable :: text(:)
    text = c_chars(spec)
    code = seams_site_table(sys, text, kinds, n)
  end function

  !> Contact-pair census for spec.
  function pair_count(sys, spec, n_pairs, n_cation, n_anion) result(code)
    type(c_ptr), value :: sys
    character(len=*), intent(in) :: spec
    integer(c_size_t), intent(out) :: n_pairs
    integer(c_int), intent(out) :: n_cation, n_anion
    integer(c_int) :: code
    character(kind=c_char), allocatable :: text(:)
    text = c_chars(spec)
    code = seams_contact_pairs(sys, text, n_pairs, n_cation, n_anion)
  end function

  !> Apolar domain size for spec at 3.5 angstrom.
  function domain_size(sys, spec, n_subset, largest, percolation) result(code)
    type(c_ptr), value :: sys
    character(len=*), intent(in) :: spec
    integer(c_int), intent(out) :: n_subset, largest
    real(c_double), intent(out) :: percolation
    integer(c_int) :: code
    character(kind=c_char), allocatable :: text(:)
    text = c_chars(spec)
    code = seams_domains(sys, 3.5d0, text, 0, n_subset, largest, percolation)
  end function
end module seams_c
