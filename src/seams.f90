! Copyright (c) d-SEAMS developers
!
!> Fortran API for d-SEAMS.
!!
!! A program `use`s this module. Handles are derived types. The last
!! finalizer, or an explicit `close`, destroys the C object. Assignment
!! shares the handle. Coordinates are `real(seams_real)` with shape
!! `(3, n)`, x/y/z down the first index, which is the same memory order
!! as the C array. A missing `stat` and a missing `errmsg` make a
!! failed call `error stop` with the library message. Present `stat`
!! receives the `seams.h` code and `errmsg` receives the detail.
module seams
  use seams_kinds, only: seams_int, seams_real, c_size_t
  use seams_support, only: handle_box, handle_share, handle_release
  implicit none
  private

  !> Working precision. It is `real64` and it matches C `double`.
  public :: seams_real
  !> Integer kind for labels, counts, and `stat`. It is `int32`.
  public :: seams_int

  !> The call succeeded.
  integer(seams_int), public, parameter :: SEAMS_OK = 0_seams_int
  !> A required pointer is null.
  integer(seams_int), public, parameter :: SEAMS_ERR_NULL = 1_seams_int
  !> A number is outside the accepted range.
  integer(seams_int), public, parameter :: SEAMS_ERR_RANGE = 2_seams_int
  !> The cell is missing or has no volume.
  integer(seams_int), public, parameter :: SEAMS_ERR_BOX = 3_seams_int
  !> A caller argument is the wrong shape.
  integer(seams_int), public, parameter :: SEAMS_ERR_ARG = 4_seams_int
  !> The handle has no frame yet.
  integer(seams_int), public, parameter :: SEAMS_ERR_STATE = 5_seams_int
  !> An allocation failed.
  integer(seams_int), public, parameter :: SEAMS_ERR_NOMEM = 6_seams_int
  !> The library hit an internal failure.
  integer(seams_int), public, parameter :: SEAMS_ERR_INTERNAL = 7_seams_int
  !> Published CHILL+ rule. Inclusive c_ij edges.
  integer(seams_int), public, parameter :: SEAMS_CHILL_PUBLISHED = 0_seams_int
  !> OVITO CHILL+ rule. Open c_ij edges.
  integer(seams_int), public, parameter :: SEAMS_CHILL_OVITO = 1_seams_int
  !> Pairs inside the cutoff.
  integer(seams_int), public, parameter :: SEAMS_GRAPH_CUTOFF = 0_seams_int
  !> Mutual four-nearest neighbours.
  integer(seams_int), public, parameter :: SEAMS_GRAPH_MUTUAL = 1_seams_int
  !> Cage graph of mutual seeds and union completions.
  integer(seams_int), public, parameter :: SEAMS_GRAPH_SEEDED = 2_seams_int
  integer(seams_int), public, parameter :: SEAMS_SOAP_PROCESS = 0_seams_int
  integer(seams_int), public, parameter :: SEAMS_SOAP_COMPONENT = 1_seams_int
  integer(seams_int), public, parameter :: SEAMS_SOAP_ANGLE = 2_seams_int
  !> CHILL cubic ice. Population counts use this index plus one.
  integer(seams_int), public, parameter :: SEAMS_LABEL_CUBIC = 0_seams_int
  !> CHILL hexagonal ice.
  integer(seams_int), public, parameter :: SEAMS_LABEL_HEXAGONAL = 1_seams_int
  !> CHILL liquid water.
  integer(seams_int), public, parameter :: SEAMS_LABEL_WATER = 2_seams_int
  !> CHILL interfacial ice.
  integer(seams_int), public, parameter :: SEAMS_LABEL_INTERFACIAL = 3_seams_int
  !> CHILL clathrate. The population count is `counts(5)`.
  integer(seams_int), public, parameter :: SEAMS_LABEL_CLATHRATE = 4_seams_int
  !> CHILL interfacial clathrate.
  integer(seams_int), public, parameter :: SEAMS_LABEL_INTERCLATHRATE = 5_seams_int
  !> CHILL atom that matched no class.
  integer(seams_int), public, parameter :: SEAMS_LABEL_UNCLASSIFIED = 6_seams_int
  !> CHILL reclassified cubic ice.
  integer(seams_int), public, parameter :: SEAMS_LABEL_RECUBIC = 7_seams_int
  !> CHILL reclassified hexagonal ice.
  integer(seams_int), public, parameter :: SEAMS_LABEL_REHEX = 8_seams_int
  !> Atom in neither cage.
  integer(seams_int), public, parameter :: SEAMS_CAGE_WATER = 0_seams_int
  !> Hexagonal cage only.
  integer(seams_int), public, parameter :: SEAMS_CAGE_HEX = 1_seams_int
  !> Double-diamond cage only.
  integer(seams_int), public, parameter :: SEAMS_CAGE_CUBIC = 2_seams_int
  !> Both cages.
  integer(seams_int), public, parameter :: SEAMS_CAGE_BOTH = 3_seams_int

  !> Number of rings of a size. A size of zero takes every one.
  integer(seams_int), public, parameter :: SEAMS_CV_RING_COUNT = 0_seams_int
  !> Number of atoms on rings of a size.
  integer(seams_int), public, parameter :: SEAMS_CV_RING_ATOMS = 1_seams_int
  !> Pairs of hexagons that face each other as in a hexagonal cage.
  integer(seams_int), public, parameter :: SEAMS_CV_HEX_BASAL_PAIRS = 2_seams_int
  !> Squared radius of gyration. An argument of -1 weights every atom alike, and a ring
  !! size weights an atom by how far it belongs to such rings.
  integer(seams_int), public, parameter :: SEAMS_CV_GYRATION_RG2 = 3_seams_int
  !> Volume of the ellipsoid with the same gyration tensor.
  integer(seams_int), public, parameter :: SEAMS_CV_GYRATION_VOLUME = 4_seams_int
  !> A state of seams_collective, by its number.
  integer(seams_int), public, parameter :: SEAMS_CV_STATE = 5_seams_int
  !> Sum of the pairwise products of the eigenvalues of the gyration tensor.
  integer(seams_int), public, parameter :: SEAMS_CV_GYRATION_E2 = 6_seams_int
  !> Pairs of equal rings of a size that stack into a prism.
  integer(seams_int), public, parameter :: SEAMS_CV_PRISM_STACKS = 7_seams_int
  !> Number of atoms with a cage label, such as SEAMS_CAGE_HEX.
  integer(seams_int), public, parameter :: SEAMS_CV_CAGE_LABEL = 8_seams_int
  !> Hexagons around the waist of a double-diamond cage.
  integer(seams_int), public, parameter :: SEAMS_CV_EQUATOR_COUNT = 9_seams_int

  !> One frame. The finalizer frees the C frame.
  type, public :: seams_frame
    private
    type(handle_box), pointer :: box => null()
  contains
    procedure, public :: set_ortho => frame_set_ortho
    procedure, public :: set_frame => frame_set_frame
    procedure, public :: read => frame_read
    procedure, public :: count => frame_count
    procedure, public :: close => frame_close
    procedure, public :: chill => frame_chill
    procedure, public :: chill_plus => frame_chill_plus
    procedure, public :: q4q6 => frame_q4q6
    procedure, public :: ql => frame_ql
    procedure, public :: steinhardt => frame_steinhardt
    procedure, public :: q6bar => frame_q6bar
    procedure, public :: soap => frame_soap
    procedure, public :: neighbours => frame_neighbours
    procedure, public :: knn => frame_knn
    procedure, public :: rings => frame_rings
    procedure, public :: cages => frame_cages
    procedure, public :: signature => frame_signature
    procedure, public :: rdf => frame_rdf
    procedure, public :: running_cn => frame_running_cn
    procedure, public :: coordination => frame_coordination
    procedure, public :: hbonds => frame_hbonds
    procedure, public :: directed_hbonds => frame_directed_hbonds
    procedure, public :: voronoi => frame_voronoi
    procedure, public :: density => frame_density
    procedure, public :: fingerprint => frame_fingerprint
    procedure, public :: contact_pairs => frame_contact_pairs
    procedure, public :: domains => frame_domains
    procedure, public :: prisms => frame_prisms
    procedure, public :: monolayer => frame_monolayer
    procedure, public :: site_kinds => frame_site_kinds
    procedure, public :: symmetry => frame_symmetry
    procedure, public :: brine => frame_brine
    procedure, public :: positions => frame_positions
    procedure, public :: types => frame_types
    procedure, public :: ids => frame_ids
    procedure, public :: molecules => frame_molecules
    procedure, public :: cell => frame_cell
    procedure, public :: set_positions => frame_set_positions
    procedure, public :: set_molecules => frame_set_molecules
    procedure, public :: stage_positions => frame_stage_positions
    procedure, public :: set_hydrogen_frame => frame_set_hydrogen_frame
    procedure, public :: tetrahedral_order => frame_tetrahedral_order
    procedure, public :: local_structure_index => frame_local_structure_index
    procedure, public :: hydrogen_bonds => frame_hydrogen_bonds
    procedure, public :: voronoi_radical => frame_voronoi_radical
    procedure, public :: ring_coverage => frame_ring_coverage
    procedure, public :: quenched_census => frame_quenched_census
    procedure, public :: density_profile => frame_density_profile
    procedure, public :: pore => frame_pore
    procedure, public :: pore_profiles => frame_pore_profiles
    procedure, public :: host_guest => frame_host_guest
    procedure, public :: molecule_centres => frame_molecule_centres
    procedure, public :: molecule_dipoles => frame_molecule_dipoles
    procedure, public :: water_vectors => frame_water_vectors
    final :: frame_final
  end type seams_frame

  !> One directed bond with persistent atom IDs and minimum-image geometry.
  type, public :: seams_hbond_edge
    integer(seams_int) :: donor, hydrogen, acceptor
    real(seams_real) :: d_da, d_ah, angle
  end type seams_hbond_edge

  !> Streaming lifetime curves. Assignment shares the accumulator.
  type, public :: seams_hbond_lifetime
    private
    type(handle_box), pointer :: box => null()
  contains
    procedure, public :: push => hbond_lifetime_push
    procedure, public :: curve => hbond_lifetime_curve
    procedure, public :: fit => hbond_lifetime_fit
    procedure, public :: close => hbond_lifetime_close
    final :: hbond_lifetime_final
  end type seams_hbond_lifetime

  !> Owned periodic Voronoi geometry. Offsets count faces and vertices from zero.
  type, public :: seams_voronoi_geometry
    real(seams_real), allocatable :: volumes(:), surface_areas(:), face_areas(:)
    integer(c_size_t), allocatable :: site_offsets(:), face_offsets(:)
    !> One-based frame indices of face neighbours.
    integer(seams_int), allocatable :: neighbours(:)
    !> Lattice image triples, shape (3, number of faces).
    integer(seams_int), allocatable :: shifts(:,:)
    !> Cartesian displacements, shape (3, number of vertices), in angstrom.
    real(seams_real), allocatable :: vertex_offsets(:,:)
  end type seams_voronoi_geometry

  !> One hydrogen bond. Atoms are one-based places in the frame.
  type, public :: seams_hydrogen_bond
    integer(seams_int) :: donor, acceptor, hydrogen
    !> Distance from donor to acceptor, angstrom.
    real(seams_real) :: distance
    !> Angle at the acceptor between donor and hydrogen, degrees.
    real(seams_real) :: angle
  end type seams_hydrogen_bond

  !> CHILL+ labels, primitive rings and hydrogen bonds of one structure.
  type, public :: seams_census
    !> Label of every atom.
    integer(seams_int), allocatable :: labels(:)
    !> Number of atoms with each label. The label k is at k + 1.
    integer(seams_int) :: counts(9) = 0_seams_int
    !> Number of rings of each size. The first index is 0, so the index is the size.
    integer(seams_int), allocatable :: rings(:)
    integer(seams_int) :: hydrogen_bonds = 0_seams_int
  end type seams_census

  !> Directions of water molecules, one column for each.
  type, public :: seams_water_vectors
    integer(seams_int), allocatable :: molecules(:)
    !> From the oxygen to the middle of its hydrogens, angstrom, and with length one.
    real(seams_real), allocatable :: oh_mid(:, :), bisector(:, :)
    !> From the first hydrogen to the second, angstrom, and with length one.
    real(seams_real), allocatable :: hh(:, :), hh_unit(:, :)
  end type seams_water_vectors

  !> Density in the bins of one coordinate: the middle of each bin, atoms and
  !! mass per cubic angstrom, and the volume of each bin.
  type, public :: seams_profile
    real(seams_real), allocatable :: coordinate(:), number(:), mass(:), volume(:)
  end type seams_profile

  !> Density around and along a pore.
  type, public :: seams_pore_profiles
    !> Against the distance from the axis in angstrom, the angle about it from
    !! -pi to pi, and the fractional coordinate along it.
    type(seams_profile) :: radial, azimuthal, axial
  end type seams_pore_profiles

  !> Axis and centre of a pore.
  type, public :: seams_pore
    !> Unit vector along the pore, and a point on it in angstrom.
    real(seams_real) :: axis(3) = 0.0_seams_real, centre(3) = 0.0_seams_real
    !> The same point in fractional coordinates.
    real(seams_real) :: fractional_centre(3) = 0.0_seams_real
    !> The edge of the cell that the axis follows, 1 to 3.
    integer(seams_int) :: edge = 0_seams_int
  end type seams_pore

  !> The surroundings of every guest in a framework.
  type, public :: seams_host_guest
    !> One-based places of the guests, and of the framework atom next to each.
    !! The latter is zero in a frame without a framework.
    integer(seams_int), allocatable :: guests(:), nearest(:)
    !> Distance to that atom, angstrom.
    real(seams_real), allocatable :: distance(:)
    !> Framework species, and contacts of shape (species, guests).
    integer(seams_int), allocatable :: types(:), contacts(:, :)
  end type seams_host_guest

  !> Mean-squared displacement, one frame at a time. Assignment shares it.
  type, public :: seams_displacement
    private
    type(handle_box), pointer :: box => null()
  contains
    procedure, public :: push => displacement_push
    procedure, public :: curve => displacement_curve
    procedure, public :: fit => displacement_fit
    procedure, public :: close => displacement_close
    final :: displacement_final
  end type seams_displacement

  !> Decay of molecular directions, one frame at a time. Assignment shares it.
  type, public :: seams_reorientation
    private
    type(handle_box), pointer :: box => null()
  contains
    procedure, public :: push => reorientation_push
    procedure, public :: curve => reorientation_curve
    procedure, public :: fit => reorientation_fit
    procedure, public :: close => reorientation_close
    final :: reorientation_final
  end type seams_reorientation

  !> Weight of a bond that falls smoothly from one to zero.
  !!
  !! With x = (r - d0) / r0 the weight is (1 - x**n) / (1 - x**m) past d0 and one
  !! before it. A factor between d_on and d_max takes it to zero. The defaults
  !! suit the oxygens of water. m = 0 stands for 2 n.
  type, public :: seams_switch
    real(seams_real) :: r0 = 0.5_seams_real, d0 = 3.0_seams_real
    integer(seams_int) :: n = 6_seams_int, m = 0_seams_int
    real(seams_real) :: d_on = 3.5_seams_real, d_max = 4.0_seams_real
  contains
    procedure, public :: value => switch_value
  end type seams_switch

  !> Smooth collective variables of one selection, kept from frame to frame.
  !! Assignment shares the workspace.
  type, public :: seams_collective
    private
    type(handle_box), pointer :: box => null()
  contains
    procedure, public :: rebuild => collective_rebuild
    procedure, public :: needs_rebuild => collective_needs_rebuild
    procedure, public :: topology => collective_topology
    procedure, public :: value => collective_value
    procedure, public :: add_clause => collective_add_clause
    procedure, public :: states => collective_states
    procedure, public :: close => collective_close
    final :: collective_final
  end type seams_collective

  !> Cutoff or neighbour graph. `offsets` and `columns` allocate copies.
  type, public :: seams_neighbours
    private
    type(handle_box), pointer :: box => null()
  contains
    procedure, public :: count => neighbour_count
    procedure, public :: offsets => neighbour_offsets
    procedure, public :: columns => neighbour_columns
    procedure, public :: chordless => neighbour_chordless
    procedure, public :: close => neighbour_close
    final :: neighbour_final
  end type seams_neighbours

  !> Primitive rings. `histogram` is 0-based: index k is rings of size k.
  type, public :: seams_rings
    private
    type(handle_box), pointer :: box => null()
    integer(seams_int) :: max_depth = 0_seams_int
  contains
    procedure, public :: count => ring_count
    procedure, public :: histogram => ring_histogram
    procedure, public :: fraction => ring_fraction
    procedure, public :: sizes => ring_sizes
    procedure, public :: symmetry => ring_symmetry
    procedure, public :: vertices => ring_vertices
    procedure, public :: winding => ring_winding
    procedure, public :: close => ring_close
    final :: ring_final
  end type seams_rings

  !> Hexagonal and double-diamond membership.
  type, public :: seams_cages
    private
    type(handle_box), pointer :: box => null()
    integer(seams_int) :: natoms = 0_seams_int
  contains
    procedure, public :: counts => cage_counts
    procedure, public :: labels => cage_labels
    procedure, public :: close => cage_close
    final :: cage_final
  end type seams_cages

  !> Topological fingerprint.
  type, public :: seams_topo
    private
    type(handle_box), pointer :: box => null()
  contains
    procedure, public :: key => topo_key
    procedure, public :: atom_key => topo_atom_key
    procedure, public :: rings => topo_rings
    procedure, public :: close => topo_close
    final :: topo_final
  end type seams_topo

  !> Planar ice/brine front.
  type, public :: seams_brine
    private
    type(handle_box), pointer :: box => null()
  contains
    procedure, public :: fronts => brine_fronts
    procedure, public :: rejection => brine_rejection
    procedure, public :: profile => brine_profile
    procedure, public :: pockets => brine_pockets
    procedure, public :: close => brine_close
    final :: brine_final
  end type seams_brine

  !> Empty frame. The caller owns the result.
  public :: new_frame
  !> Create a streaming hydrogen-bond lifetime accumulator.
  public :: new_hbond_lifetime
  !> Create a mean-squared displacement accumulator.
  public :: new_displacement
  !> Create an accumulator for the decay of molecular directions.
  public :: new_reorientation
  !> Create a workspace for smooth collective variables.
  public :: new_collective
  !> Path of every atom across the boundaries of the cell.
  public :: unwrap_positions
  !> Path of the centre of every molecule.
  public :: unwrap_centres
  !> How well vectors align with an axis.
  public :: orientation_order
  !> Library version text.
  public :: version_text
  !> Set the OpenMP width. Zero restores the default.
  public :: set_num_threads
  !> Width the next analysis will request.
  public :: num_threads
  !> Name of a CHILL label code.
  public :: label_name
  !> Name of a status code.
  public :: status_text
  !> Number of frames in a trajectory path.
  public :: path_nframes
  !> True when the loaded libseams reads chemfiles trajectories (PDB, GRO and the other chemfiles formats).
  public :: has_chemfiles
  !> True when the loaded libseams reads EON CON files through readcon-core.
  public :: has_readcon
  !> Directory where has_chemfiles and has_readcon write their probe file.
  public :: probe_directory

  public :: assignment(=)
  interface assignment(=)
    module procedure frame_assign
    module procedure hbond_lifetime_assign
    module procedure neighbour_assign
    module procedure ring_assign
    module procedure cage_assign
    module procedure topo_assign
    module procedure brine_assign
    module procedure displacement_assign
    module procedure reorientation_assign
    module procedure collective_assign
  end interface

  interface
    module function new_frame(stat, errmsg) result(self)
      type(seams_frame) :: self
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end function

    !> Lag and stride are measured in saved frames; dt is their spacing.
    module function new_hbond_lifetime(max_lag, dt, origin_stride, directed, stat, errmsg) result(self)
      integer(seams_int), intent(in) :: max_lag
      real(seams_real), intent(in) :: dt
      integer(seams_int), intent(in), optional :: origin_stride
      logical, intent(in), optional :: directed
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
      type(seams_hbond_lifetime) :: self
    end function

    !> Push one saved frame, including an empty frame when no bonds exist.
    module subroutine hbond_lifetime_push(self, donors, acceptors, stat, errmsg)
      class(seams_hbond_lifetime), intent(inout) :: self
      integer(seams_int), target, contiguous, intent(in) :: donors(:), acceptors(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Copy time, intermittent correlation, continuous survival and origin counts.
    module subroutine hbond_lifetime_curve(self, time, intermittent, continuous, origins, stat, errmsg)
      class(seams_hbond_lifetime), intent(in) :: self
      real(seams_real), allocatable, target, intent(out) :: time(:), intermittent(:), continuous(:)
      integer(c_size_t), allocatable, target, intent(out) :: origins(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Fit integrated and single-exponential relaxation times to the curves.
    module subroutine hbond_lifetime_fit(self, tau_c_int, tau_c_exp, tau_s_int, tau_s_exp, &
        t_start, t_end, stat, errmsg)
      class(seams_hbond_lifetime), intent(in) :: self
      real(seams_real), intent(out) :: tau_c_int, tau_c_exp, tau_s_int, tau_s_exp
      real(seams_real), intent(in), optional :: t_start, t_end
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module function version_text() result(text)
      character(len=:), allocatable :: text
    end function

    module subroutine set_num_threads(n, stat, errmsg)
      integer(seams_int), intent(in) :: n
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module function num_threads() result(n)
      integer(seams_int) :: n
    end function

    module function label_name(code) result(text)
      integer(seams_int), intent(in) :: code
      character(len=:), allocatable :: text
    end function

    module function status_text(code) result(text)
      integer(seams_int), intent(in) :: code
      character(len=:), allocatable :: text
    end function

    module function path_nframes(path, stat, errmsg) result(nframes)
      character(len=*), intent(in) :: path
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
      integer(seams_int) :: nframes
    end function

    !> Asks the loaded libseams, by reading a one-atom PDB it writes in the
    !! first of `TMPDIR`, `TEMP`, `TMP` and the working directory that can
    !! be written. A missing or unwritable directory is skipped. When none
    !! can be written, the query is false and one diagnostic is printed.
    !! The probe runs once per process, behind an in-process once-guard
    !! (a C11 `<stdatomic.h>` compare-and-swap, no lock file and no OS
    !! mutex), then its answer is cached; every caller but the one that
    !! runs it blocks until it finishes, so concurrent calls from
    !! different threads never race. A build of this package does not
    !! decide the answer.
    module function has_chemfiles() result(yes)
      logical :: yes
    end function

    !> Asks the loaded libseams, by reading a four-atom EON CON it writes in
    !! the first of `TMPDIR`, `TEMP`, `TMP` and the working directory that
    !! can be written. A missing or unwritable directory is skipped. When
    !! none can be written, the query is false and one diagnostic is printed.
    !! The probe runs once per process, behind an in-process once-guard
    !! (a C11 `<stdatomic.h>` compare-and-swap, no lock file and no OS
    !! mutex), then its answer is cached; every caller but the one that
    !! runs it blocks until it finishes, so concurrent calls from
    !! different threads never race. A build of this package does not
    !! decide the answer.
    module function has_readcon() result(yes)
      logical :: yes
    end function

    !> The directory `has_chemfiles` and `has_readcon` write into.
    !! Empty when `TMPDIR`, `TEMP`, `TMP` and the working directory are
    !! all missing or unwritable. A subroutine, not a function returning
    !! an allocatable `character`, on purpose: see the comment on
    !! `temp_directory` in `seams_methods.f90`.
    module subroutine probe_directory(dir)
      character(len=:), allocatable, intent(out) :: dir
    end subroutine

    !> `xyz` has shape `(3, n)`. Lengths are angstrom. The origin defaults to zero.
    module subroutine frame_set_ortho(self, xyz, lx, ly, lz, ox, oy, oz, types, ids, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      real(seams_real), intent(in), contiguous :: xyz(:, :)
      real(seams_real), intent(in) :: lx, ly, lz
      real(seams_real), intent(in), optional :: ox, oy, oz
      integer(seams_int), intent(in), optional, contiguous :: types(:), ids(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> `box` is ox, oy, oz, lx, ly, lz, xy, xz, yz.
    module subroutine frame_set_frame(self, xyz, box, types, ids, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      real(seams_real), intent(in), contiguous :: xyz(:, :)
      real(seams_real), intent(in) :: box(9)
      integer(seams_int), intent(in), optional, contiguous :: types(:), ids(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> `frame` is 1-based. A negative `type_filter` keeps every atom. Zero guesses oxygen.
    module subroutine frame_read(self, path, frame, type_filter, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      character(len=*), intent(in) :: path
      integer(seams_int), intent(in), optional :: frame, type_filter
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module function frame_count(self) result(n)
      class(seams_frame), intent(in) :: self
      integer(seams_int) :: n
    end function

    module subroutine frame_chill(self, labels, counts, cutoff, typ, graph, rule, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      integer(seams_int), allocatable, intent(out) :: labels(:)
      integer(seams_int), allocatable, intent(out), optional :: counts(:)
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: typ, graph, rule
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module subroutine frame_chill_plus(self, labels, counts, cutoff, typ, graph, rule, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      integer(seams_int), allocatable, intent(out) :: labels(:)
      integer(seams_int), allocatable, intent(out), optional :: counts(:)
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: typ, graph, rule
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module subroutine frame_q4q6(self, q4, q6, cutoff, typ, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      real(seams_real), allocatable, intent(out) :: q4(:), q6(:)
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: typ
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> `order_l` is 3, 4, 6, 8, or 12. `qlbar` is omitted to skip the average.
    module subroutine frame_ql(self, order_l, ql, qlbar, cutoff, typ, graph, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      integer(seams_int), intent(in) :: order_l
      real(seams_real), allocatable, intent(out) :: ql(:)
      real(seams_real), allocatable, intent(out), optional :: qlbar(:)
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: typ, graph
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module subroutine frame_steinhardt(self, order_l, ql, qlbar, cutoff, typ, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      integer(seams_int), intent(in) :: order_l
      real(seams_real), allocatable, intent(out) :: ql(:)
      real(seams_real), allocatable, intent(out), optional :: qlbar(:)
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: typ
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> `ice_cut` defaults to 0.36. At least one of the outputs is required.
    module subroutine frame_q6bar(self, q6bar, mean, median, n_ice, cutoff, typ, ice_cut, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      real(seams_real), allocatable, intent(out), optional :: q6bar(:)
      real(seams_real), intent(out), optional :: mean, median
      integer(seams_int), intent(out), optional :: n_ice
      real(seams_real), intent(in), optional :: cutoff, ice_cut
      integer(seams_int), intent(in), optional :: typ
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> SOAP power spectra. `values(:, i)` belongs to atom `i`. `n_max` radial
    !! functions and `l_max` default to 4, `cutoff` to 3.5 and `sigma`, the width of
    !! the Gaussians, to 0.5 angstroms. `jacobian(k, j, p, i)` is the derivative of
    !! `values(p, i)` by coordinate `k` of atom `j`. It needs a libseams built with
    !! rgdesc. Any other refuses it with `SEAMS_ERR_ARG`. `route` is
    !! `SEAMS_SOAP_COMPONENT`, the faster one, or `SEAMS_SOAP_ANGLE`, which sums
    !! over the spherical harmonics of the library. The two agree to rounding. The default `SEAMS_SOAP_PROCESS` takes the route the
    !! environment variable `SEAMS_SOAP` names, or the faster one.
    module subroutine frame_soap(self, values, jacobian, n_max, l_max, cutoff, sigma, stat, &
        errmsg, route)
      class(seams_frame), intent(inout) :: self
      real(seams_real), allocatable, intent(out) :: values(:, :)
      real(seams_real), allocatable, intent(out), optional :: jacobian(:, :, :, :)
      integer(seams_int), intent(in), optional :: n_max, l_max
      real(seams_real), intent(in), optional :: cutoff, sigma
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
      integer(seams_int), intent(in), optional :: route
    end subroutine

    module function frame_neighbours(self, cutoff, typ, graph, stat, errmsg) result(list)
      class(seams_frame), intent(inout) :: self
      type(seams_neighbours) :: list
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: typ, graph
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end function

    !> `mutual` defaults to true.
    module function frame_knn(self, k, cutoff, typ, mutual, stat, errmsg) result(list)
      class(seams_frame), intent(inout) :: self
      integer(seams_int), intent(in) :: k
      type(seams_neighbours) :: list
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: typ
      logical, intent(in), optional :: mutual
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end function

    !> `max_depth` defaults to 6 and must be from 3 through 12.
    module function frame_rings(self, cutoff, typ, graph, max_depth, stat, errmsg) result(rings)
      class(seams_frame), intent(inout) :: self
      type(seams_rings) :: rings
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: typ, graph, max_depth
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end function

    !> `graph` defaults to the seeded cage graph. `k` defaults to 4.
    module function frame_cages(self, cutoff, typ, graph, k, complete, stat, errmsg) result(cages)
      class(seams_frame), intent(inout) :: self
      type(seams_cages) :: cages
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: typ, graph, k
      logical, intent(in), optional :: complete
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end function

    !> `spec` is a census such as "512" or a name such as "hc".
    module subroutine frame_signature(self, spec, n_cages, n_atoms, cutoff, typ, graph, stat, errmsg, edges)
      class(seams_frame), intent(inout) :: self
      character(len=*), intent(in) :: spec
      integer(seams_int), intent(out) :: n_cages, n_atoms
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: typ, graph
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
      !> Shortest and longest edge of a face, for a census such as "512". Without it the
      !! range of water applies, 2.65 to 3.15 angstrom. A name such as "hc" has no range.
      real(seams_real), intent(in), optional :: edges(2)
    end subroutine

    module subroutine frame_rdf(self, r, g, volume, rmax, bins, type_i, type_j, count, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      real(seams_real), allocatable, intent(out) :: r(:), g(:)
      real(seams_real), intent(out), optional :: volume
      real(seams_real), intent(in), optional :: rmax
      integer(seams_int), intent(in), optional :: bins, type_i, type_j
      integer(seams_int), allocatable, intent(out), optional :: count(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module subroutine frame_running_cn(self, r, cn, rmax, bins, type_i, type_j, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      real(seams_real), allocatable, intent(out) :: r(:), cn(:)
      real(seams_real), intent(in), optional :: rmax
      integer(seams_int), intent(in), optional :: bins, type_i, type_j
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module function frame_coordination(self, rmax, bins, type_i, type_j, stat, errmsg) result(cn)
      class(seams_frame), intent(inout) :: self
      real(seams_real), intent(in), optional :: rmax
      integer(seams_int), intent(in), optional :: bins, type_i, type_j
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
      real(seams_real) :: cn
    end function

    module function frame_hbonds(self, cutoff, oxygen_type, hydrogen_type, dist, angle, stat, errmsg) &
        result(n_bonds)
      class(seams_frame), intent(inout) :: self
      real(seams_real), intent(in), optional :: cutoff, dist, angle
      integer(seams_int), intent(in), optional :: oxygen_type, hydrogen_type
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
      integer(seams_int) :: n_bonds
    end function

    !> Directed edges for independent donor and acceptor type sets.
    module subroutine frame_directed_hbonds(self, donor_types, acceptor_types, edges, &
        hydrogen_type, cutoff, dist, angle, exclude_same_mol, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      integer(seams_int), target, contiguous, intent(in) :: donor_types(:), acceptor_types(:)
      type(seams_hbond_edge), allocatable, intent(out) :: edges(:)
      integer(seams_int), intent(in), optional :: hydrogen_type
      real(seams_real), intent(in), optional :: cutoff, dist, angle
      logical, intent(in), optional :: exclude_same_mol
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Copy certified periodic cell volumes, areas and image-resolved faces.
    module subroutine frame_voronoi(self, cells, seed_radius, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      type(seams_voronoi_geometry), intent(out) :: cells
      real(seams_real), intent(in), optional :: seed_radius
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> `axis` is 0, 1, or 2. It defaults to 2.
    module subroutine frame_density(self, z, rho, typ, bins, axis, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      real(seams_real), allocatable, intent(out) :: z(:), rho(:)
      integer(seams_int), intent(in), optional :: typ, bins, axis
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> `colors` partitions keys by atom type. `colours` is the deprecated
    !> spelling of that keyword. Giving both different values is an error.
    module function frame_fingerprint(self, cutoff, typ, k, graph, hops, colors, colours, stat, errmsg) &
        result(fp)
      class(seams_frame), intent(inout) :: self
      type(seams_topo) :: fp
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: typ, k, graph, hops
      logical, intent(in), optional :: colors, colours
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end function

    module subroutine frame_contact_pairs(self, spec, n_pairs, n_cation, n_anion, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      character(len=*), intent(in) :: spec
      integer(seams_int), intent(out) :: n_pairs, n_cation, n_anion
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> `polar` false is the apolar subset.
    module subroutine frame_domains(self, spec, n_subset, largest, percolation, cutoff, polar, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      character(len=*), intent(in) :: spec
      integer(seams_int), intent(out) :: n_subset, largest
      real(seams_real), intent(out) :: percolation
      real(seams_real), intent(in), optional :: cutoff
      logical, intent(in), optional :: polar
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module subroutine frame_prisms(self, perfect, imperfect, cutoff, typ, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      integer(seams_int), allocatable, intent(out) :: perfect(:), imperfect(:)
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: typ
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module subroutine frame_monolayer(self, counts, sheet_area, cutoff, typ, max_depth, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      integer(seams_int), allocatable, intent(out) :: counts(:)
      real(seams_real), intent(in) :: sheet_area
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: typ, max_depth
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module subroutine frame_site_kinds(self, spec, kinds, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      character(len=*), intent(in) :: spec
      integer(seams_int), allocatable, intent(out) :: kinds(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> A non-positive `shell_rmsd` selects the library ceiling.
    module subroutine frame_symmetry(self, labels, shell_rmsd, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      integer(seams_int), allocatable, intent(out) :: labels(:)
      real(seams_real), intent(in), optional :: shell_rmsd
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> `ice(i)` nonzero marks atom i as ice. `axis` defaults to 2. `n_bins` 0 selects 20.
    module function frame_brine(self, ice, water_type, ion_type, n_bins, axis, stat, errmsg) result(front)
      class(seams_frame), intent(inout) :: self
      integer(seams_int), intent(in), contiguous :: ice(:)
      type(seams_brine) :: front
      integer(seams_int), intent(in), optional :: water_type, ion_type, n_bins, axis
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end function

    module function neighbour_count(self) result(n)
      class(seams_neighbours), intent(in) :: self
      integer(seams_int) :: n
    end function
    module subroutine neighbour_offsets(self, offsets, stat, errmsg)
      class(seams_neighbours), intent(in) :: self
      integer(seams_int), allocatable, intent(out) :: offsets(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine
    module subroutine neighbour_columns(self, columns, stat, errmsg)
      class(seams_neighbours), intent(in) :: self
      integer(seams_int), allocatable, intent(out) :: columns(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module function ring_count(self) result(n)
      class(seams_rings), intent(in) :: self
      integer(seams_int) :: n
    end function
    module subroutine ring_histogram(self, counts, stat, errmsg)
      class(seams_rings), intent(in) :: self
      integer(seams_int), allocatable, intent(out) :: counts(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine
    !> `size` 0 counts atoms that sit on any ring.
    module subroutine ring_fraction(self, size, fraction, stat, errmsg)
      class(seams_rings), intent(in) :: self
      integer(seams_int), intent(in) :: size
      real(seams_real), intent(out) :: fraction
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine
    module subroutine ring_sizes(self, sizes, stat, errmsg)
      class(seams_rings), intent(in) :: self
      integer(seams_int), allocatable, intent(out) :: sizes(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine
    module subroutine ring_symmetry(self, codes, stat, errmsg)
      class(seams_rings), intent(in) :: self
      integer(seams_int), allocatable, intent(out) :: codes(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine
    !> `index` is 1-based.
    module subroutine ring_vertices(self, index, atoms, stat, errmsg)
      class(seams_rings), intent(in) :: self
      integer(seams_int), intent(in) :: index
      integer(seams_int), allocatable, intent(out) :: atoms(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module subroutine cage_counts(self, n_hex, n_cubic, n_water, n_both, stat, errmsg)
      class(seams_cages), intent(in) :: self
      integer(seams_int), intent(out) :: n_hex, n_cubic, n_water, n_both
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine
    module subroutine cage_labels(self, labels, stat, errmsg)
      class(seams_cages), intent(in) :: self
      integer(seams_int), allocatable, intent(out) :: labels(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module subroutine topo_key(self, key, stat, errmsg)
      class(seams_topo), intent(in) :: self
      character(len=:), allocatable, intent(out) :: key
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine
    !> `index` is 1-based.
    module subroutine topo_atom_key(self, index, key, stat, errmsg)
      class(seams_topo), intent(in) :: self
      integer(seams_int), intent(in) :: index
      character(len=:), allocatable, intent(out) :: key
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine
    module subroutine topo_rings(self, counts, stat, errmsg)
      class(seams_topo), intent(in) :: self
      integer(seams_int), allocatable, intent(out) :: counts(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    module subroutine brine_fronts(self, z_enter, z_exit, thickness, found, stat, errmsg)
      class(seams_brine), intent(in) :: self
      real(seams_real), intent(out), optional :: z_enter, z_exit, thickness
      integer(seams_int), intent(out), optional :: found
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine
    module subroutine brine_rejection(self, c_ice, c_liquid, k, defined, stat, errmsg)
      class(seams_brine), intent(in) :: self
      real(seams_real), intent(out), optional :: c_ice, c_liquid, k
      integer(seams_int), intent(out), optional :: defined
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine
    module subroutine brine_profile(self, z_mid, molality, ice_fraction, stat, errmsg)
      class(seams_brine), intent(in) :: self
      real(seams_real), allocatable, intent(out) :: z_mid(:), molality(:), ice_fraction(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine
    module subroutine brine_pockets(self, n_pockets, reservoir_waters, stat, errmsg)
      class(seams_brine), intent(in) :: self
      integer(seams_int), intent(out) :: n_pockets, reservoir_waters
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Coordinates of the frame, shape (3, n), angstrom.
    module subroutine frame_positions(self, xyz, stat, errmsg)
      class(seams_frame), intent(in) :: self
      real(seams_real), allocatable, target, intent(out) :: xyz(:, :)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Species of every atom, in stored order.
    module subroutine frame_types(self, types, stat, errmsg)
      class(seams_frame), intent(in) :: self
      integer(seams_int), allocatable, target, intent(out) :: types(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Id of every atom, in stored order.
    module subroutine frame_ids(self, ids, stat, errmsg)
      class(seams_frame), intent(in) :: self
      integer(seams_int), allocatable, intent(out) :: ids(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Molecule of every atom, in stored order.
    module subroutine frame_molecules(self, molecules, stat, errmsg)
      class(seams_frame), intent(in) :: self
      integer(seams_int), allocatable, target, intent(out) :: molecules(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> The cell: origin, edges, then the tilts xy, xz and yz.
    module subroutine frame_cell(self, box, stat, errmsg)
      class(seams_frame), intent(in) :: self
      real(seams_real), target, intent(out) :: box(9)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Move the atoms, and change the cell when `box` is present. Types and ids
    !! stay. A failed call leaves the frame as it was.
    module subroutine frame_set_positions(self, xyz, box, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      real(seams_real), contiguous, target, intent(in) :: xyz(:, :)
      real(seams_real), target, intent(in), optional :: box(9)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Name the molecule of every atom.
    module subroutine frame_set_molecules(self, molecules, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      integer(seams_int), contiguous, target, intent(in) :: molecules(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Keep a second copy of the atoms, about 72 bytes for each, so that
    !! `set_positions` reads its input once.
    module subroutine frame_stage_positions(self, enable, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      logical, intent(in) :: enable
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Store heavy atoms and hydrogens that come as two arrays. The hydrogens
    !! follow the heavy atoms in the frame.
    module subroutine frame_set_hydrogen_frame(self, heavy_xyz, heavy_types, hydrogen_xyz, &
        hydrogen_types, box, heavy_ids, heavy_molecules, hydrogen_ids, hydrogen_molecules, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      real(seams_real), contiguous, target, intent(in) :: heavy_xyz(:, :), hydrogen_xyz(:, :)
      integer(seams_int), intent(in) :: heavy_types(:), hydrogen_types(:)
      real(seams_real), target, intent(in) :: box(9)
      integer(seams_int), intent(in), optional :: heavy_ids(:), heavy_molecules(:)
      integer(seams_int), intent(in), optional :: hydrogen_ids(:), hydrogen_molecules(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Tetrahedral order of Errington and Debenedetti, one value for each centre.
    !! Without `cutoff` the shell is the four nearest partners, and with it every
    !! partner up to that distance. A centre with fewer than four has NaN.
    module subroutine frame_tetrahedral_order(self, q, cutoff, centres, partners, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      real(seams_real), allocatable, target, intent(out) :: q(:)
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: centres(:), partners(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Local structure index of Shiratani and Sasai, one value for each centre.
    !! The cutoff is 3.7 angstrom unless it is given.
    module subroutine frame_local_structure_index(self, lsi, cutoff, centres, partners, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      real(seams_real), allocatable, target, intent(out) :: lsi(:)
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: centres(:), partners(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Every hydrogen bond, ordered by donor, acceptor and hydrogen.
    module subroutine frame_hydrogen_bonds(self, bonds, cutoff, oxygen_type, hydrogen_type, dist, &
        angle, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      type(seams_hydrogen_bond), allocatable, intent(out) :: bonds(:)
      real(seams_real), intent(in), optional :: cutoff, dist, angle
      integer(seams_int), intent(in), optional :: oxygen_type, hydrogen_type
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Compare the frame with the same atoms after a quench. `box` is the cell after it, when
    !! that changed. `typ` and `max_depth` bound the labels and the rings, and the other limits
    !! are those of hydrogen_bonds.
    module subroutine frame_quenched_census(self, quenched, before, after, changed_labels, &
        changed_rings, changed_bonds, box, cutoff, typ, graph, max_depth, oxygen_type, &
        hydrogen_type, dist, angle, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      !> Coordinates after the quench, angstrom.
      real(seams_real), contiguous, target, intent(in) :: quenched(:, :)
      type(seams_census), intent(out) :: before, after
      !> Atoms with another label.
      integer(seams_int), intent(out), optional :: changed_labels
      !> Sum over the sizes of the difference in rings.
      integer(seams_int), intent(out), optional :: changed_rings
      !> Hydrogen bonds of only one of the two structures.
      integer(seams_int), intent(out), optional :: changed_bonds
      real(seams_real), target, intent(in), optional :: box(9)
      real(seams_real), intent(in), optional :: cutoff, dist, angle
      integer(seams_int), intent(in), optional :: typ, graph, max_depth, oxygen_type, hydrogen_type
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Radical cells. A point belongs to the atom for which the squared distance
    !! less the squared radius is least.
    module subroutine frame_voronoi_radical(self, cells, radii, seed_radius, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      type(seams_voronoi_geometry), intent(out) :: cells
      real(seams_real), contiguous, target, intent(in) :: radii(:)
      real(seams_real), intent(in), optional :: seed_radius
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Area that the primitive rings cover on each face of the cell, square
    !! angstrom. Rings have up to `max_depth` members, at most six.
    module subroutine frame_ring_coverage(self, xy, xz, yz, cutoff, typ, max_depth, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      real(seams_real), intent(out) :: xy, xz, yz
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(in), optional :: typ, max_depth
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Density along an edge of the cell, 1 to 3, or along a direction. The
    !! coordinate is fractional, and the first bin starts at `origin`.
    module subroutine frame_density_profile(self, profile, bins, edge, direction, origin, masses, typ, &
        stat, errmsg)
      class(seams_frame), intent(inout) :: self
      type(seams_profile), target, intent(out) :: profile
      integer(seams_int), intent(in), optional :: bins, edge, typ
      real(seams_real), target, intent(in), optional :: direction(3)
      real(seams_real), intent(in), optional :: origin, masses(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Axis and centre of a pore. It follows the longest edge of the cell unless
    !! `edge` or a parallel `direction` is given, and runs through the periodic
    !! centroid of `framework_type` unless a fractional `centre` is given.
    module subroutine frame_pore(self, pore, edge, direction, centre, framework_type, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      type(seams_pore), target, intent(out) :: pore
      integer(seams_int), intent(in), optional :: edge, framework_type
      real(seams_real), target, intent(in), optional :: direction(3), centre(3)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Density around and along a pore. `bins` are the numbers of radial, azimuthal
    !! and axial bins. `r_max` is the outer radius, and zero covers the whole face.
    !! The pore is placed as by `pore`.
    module subroutine frame_pore_profiles(self, profiles, bins, r_max, typ, origin, masses, edge, &
        direction, centre, framework_type, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      type(seams_pore_profiles), target, intent(out) :: profiles
      integer(seams_int), intent(in), optional :: bins(3), typ, edge, framework_type
      real(seams_real), intent(in), optional :: r_max, origin, masses(:)
      real(seams_real), target, intent(in), optional :: direction(3), centre(3)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> The framework atom next to every guest, and its contacts by species. A
    !! framework type of zero takes every species but the guest's.
    module subroutine frame_host_guest(self, found, guest_type, framework_type, cutoff, stat, errmsg)
      class(seams_frame), intent(inout) :: self
      type(seams_host_guest), target, intent(out) :: found
      integer(seams_int), intent(in) :: guest_type
      integer(seams_int), intent(in), optional :: framework_type
      real(seams_real), intent(in), optional :: cutoff
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Centre of every molecule, with its atoms put together across the cell.
    !! `ids` names the molecules in place of the stored ones.
    module subroutine frame_molecule_centres(self, molecules, centres, masses, ids, stat, errmsg)
      class(seams_frame), intent(in) :: self
      integer(seams_int), allocatable, target, intent(out) :: molecules(:)
      real(seams_real), allocatable, target, intent(out) :: centres(:, :)
      real(seams_real), intent(in), optional :: masses(:)
      integer(seams_int), intent(in), optional :: ids(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Dipole of every molecule, and its direction. Without `charges` the vector is
    !! the mean from the first atom of a molecule to the others.
    module subroutine frame_molecule_dipoles(self, molecules, dipoles, directions, charges, ids, stat, errmsg)
      class(seams_frame), intent(in) :: self
      integer(seams_int), allocatable, target, intent(out) :: molecules(:)
      real(seams_real), allocatable, target, intent(out) :: dipoles(:, :), directions(:, :)
      real(seams_real), intent(in), optional :: charges(:)
      integer(seams_int), intent(in), optional :: ids(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Bisector and hydrogen line of every water. The types are 1 and 2 unless given.
    module subroutine frame_water_vectors(self, water, oxygen_type, hydrogen_type, stat, errmsg)
      class(seams_frame), intent(in) :: self
      type(seams_water_vectors), target, intent(out) :: water
      integer(seams_int), intent(in), optional :: oxygen_type, hydrogen_type
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Cells that each ring crosses along an edge, 1 to 3, with the sign of its
    !! sense, and whether the ring closes without crossing any.
    module subroutine ring_winding(self, edge, winding, contractible, stat, errmsg)
      class(seams_rings), intent(in) :: self
      integer(seams_int), intent(in) :: edge
      integer(seams_int), allocatable, target, intent(out) :: winding(:)
      logical, allocatable, intent(out), optional :: contractible(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Cycles of `length` atoms without a shortcut, one column for each, and the
    !! number of cycles through every atom.
    module subroutine neighbour_chordless(self, length, cycles, per_atom, stat, errmsg)
      class(seams_neighbours), intent(in) :: self
      integer(seams_int), intent(in) :: length
      integer(seams_int), allocatable, target, intent(out) :: cycles(:, :)
      integer(seams_int), allocatable, target, intent(out), optional :: per_atom(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Displacement of `n` particles. `dt` is the time from frame to frame, a zero
    !! `max_lag` keeps every lag, and `axis` splits the displacement.
    module function new_displacement(n, dt, max_lag, origin_stride, axis, stat, errmsg) result(self)
      integer(seams_int), intent(in) :: n
      real(seams_real), intent(in), optional :: dt
      integer(seams_int), intent(in), optional :: max_lag, origin_stride
      real(seams_real), intent(in), optional :: axis(3)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
      type(seams_displacement) :: self
    end function

    !> Add the next frame. With `box` the positions may be wrapped.
    module subroutine displacement_push(self, xyz, box, stat, errmsg)
      class(seams_displacement), intent(inout) :: self
      real(seams_real), contiguous, target, intent(in) :: xyz(:, :)
      real(seams_real), target, intent(in), optional :: box(9)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Displacement against time, in three dimensions, along the axis and across it,
    !! square angstrom.
    module subroutine displacement_curve(self, time, total, axial, lateral, origins, stat, errmsg)
      class(seams_displacement), intent(in) :: self
      real(seams_real), allocatable, target, intent(out) :: time(:), total(:), axial(:), lateral(:)
      integer(c_size_t), allocatable, target, intent(out), optional :: origins(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Diffusion coefficients from a straight line between two times, and the
    !! exponent of time. Without times the fit takes a tenth to a half of the curve.
    module subroutine displacement_fit(self, total, axial, lateral, exponent, t_start, t_end, stat, errmsg)
      class(seams_displacement), intent(in) :: self
      real(seams_real), intent(out) :: total
      real(seams_real), intent(out), optional :: axial, lateral, exponent
      real(seams_real), intent(in), optional :: t_start, t_end
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Decay of `n` directions. The arguments are as for new_displacement.
    module function new_reorientation(n, dt, max_lag, origin_stride, stat, errmsg) result(self)
      integer(seams_int), intent(in) :: n
      real(seams_real), intent(in), optional :: dt
      integer(seams_int), intent(in), optional :: max_lag, origin_stride
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
      type(seams_reorientation) :: self
    end function

    !> Add the directions of the next frame, shape (3, n).
    module subroutine reorientation_push(self, vectors, stat, errmsg)
      class(seams_reorientation), intent(inout) :: self
      real(seams_real), contiguous, target, intent(in) :: vectors(:, :)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Mean cosine of the angle turned by, and its second Legendre polynomial.
    module subroutine reorientation_curve(self, time, c1, c2, origins, stat, errmsg)
      class(seams_reorientation), intent(in) :: self
      real(seams_real), allocatable, target, intent(out) :: time(:), c1(:), c2(:)
      integer(c_size_t), allocatable, target, intent(out), optional :: origins(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Integral of each correlation up to where it first reaches zero, and the decay
    !! time of one exponential through it, which is NaN for a curve that does not decay.
    module subroutine reorientation_fit(self, c1_integral, c1_exponential, c2_integral, &
        c2_exponential, t_start, t_end, stat, errmsg)
      class(seams_reorientation), intent(in) :: self
      real(seams_real), intent(out) :: c1_integral, c1_exponential, c2_integral, c2_exponential
      real(seams_real), intent(in), optional :: t_start, t_end
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Path of every atom across the boundaries of the cell. `xyz` has shape
    !! (3, n, frames), and `boxes` one column of nine numbers, or one for each frame.
    module subroutine unwrap_positions(xyz, boxes, unwrapped, stat, errmsg)
      real(seams_real), contiguous, target, intent(in) :: xyz(:, :, :), boxes(:, :)
      real(seams_real), allocatable, target, intent(out) :: unwrapped(:, :, :)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Path of the centre of every molecule, shape (3, molecules, frames). `ids` has
    !! the molecule of each atom.
    module subroutine unwrap_centres(xyz, boxes, ids, molecules, centres, masses, stat, errmsg)
      real(seams_real), contiguous, target, intent(in) :: xyz(:, :, :), boxes(:, :)
      integer(seams_int), intent(in) :: ids(:)
      integer(seams_int), allocatable, target, intent(out) :: molecules(:)
      real(seams_real), allocatable, target, intent(out) :: centres(:, :, :)
      real(seams_real), intent(in), optional :: masses(:)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Cosine of the angle between each vector and an axis, its second Legendre
    !! polynomial, and the mean of both.
    module subroutine orientation_order(vectors, axis, cos_theta, p2, mean_p1, mean_p2, stat, errmsg)
      real(seams_real), contiguous, target, intent(in) :: vectors(:, :)
      real(seams_real), target, intent(in) :: axis(3)
      real(seams_real), allocatable, target, intent(out) :: cos_theta(:), p2(:)
      real(seams_real), intent(out), optional :: mean_p1, mean_p2
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Weight at the distance `r`, angstrom, and its slope.
    module subroutine switch_value(self, r, weight, slope, stat, errmsg)
      class(seams_switch), intent(in) :: self
      real(seams_real), intent(in) :: r
      real(seams_real), intent(out) :: weight
      real(seams_real), target, intent(out), optional :: slope
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Workspace for rings of up to `max_ring` members, from 3 to 10.
    module function new_collective(bond, max_ring, stat, errmsg) result(self)
      type(seams_switch), intent(in), optional :: bond
      integer(seams_int), intent(in), optional :: max_ring
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
      type(seams_collective) :: self
    end function

    !> List the bonds and candidate rings of a frame. The lists stay right until an
    !! atom has moved by half of `skin`, which is 0.5 angstrom unless given.
    module subroutine collective_rebuild(self, frame, typ, atoms, skin, stat, errmsg)
      class(seams_collective), intent(inout) :: self
      class(seams_frame), intent(in) :: frame
      integer(seams_int), intent(in), optional :: typ, atoms(:)
      real(seams_real), intent(in), optional :: skin
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Whether the lists no longer fit a frame.
    module function collective_needs_rebuild(self, frame, stat, errmsg) result(stale)
      class(seams_collective), intent(in) :: self
      class(seams_frame), intent(in) :: frame
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
      logical :: stale
    end function

    !> Numbers of listed bonds, candidate rings and candidate pairs of hexagons.
    module subroutine collective_topology(self, bonds, rings, hexagon_pairs, stat, errmsg)
      class(seams_collective), intent(in) :: self
      integer(seams_int), intent(out) :: bonds
      integer(seams_int), intent(out), optional :: rings, hexagon_pairs
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> A variable such as SEAMS_CV_RING_COUNT, and its derivative by the coordinates,
    !! shape (3, n). `arg` is the ring size, the weight, the label or the state.
    module subroutine collective_value(self, frame, kind, value, arg, gradient, stat, errmsg)
      class(seams_collective), intent(inout) :: self
      class(seams_frame), intent(in) :: frame
      integer(seams_int), intent(in) :: kind
      real(seams_real), intent(out) :: value
      integer(seams_int), intent(in), optional :: arg
      real(seams_real), allocatable, target, intent(out), optional :: gradient(:, :)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> Add a condition to a state. A state is the product of its conditions. Zero opens
    !! a new state, and `state` returns its number. The condition rises from zero to one
    !! as the variable passes `threshold`, over about `width`, or falls when `above` is
    !! false. A condition on SEAMS_CV_STATE with zero width reads an earlier state.
    module subroutine collective_add_clause(self, state, kind, threshold, width, arg, above, stat, errmsg)
      class(seams_collective), intent(inout) :: self
      integer(seams_int), intent(inout) :: state
      integer(seams_int), intent(in) :: kind
      real(seams_real), intent(in) :: threshold, width
      integer(seams_int), intent(in), optional :: arg
      logical, intent(in), optional :: above
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine

    !> How far the frame lies in each state, from zero to one, and the derivatives by
    !! the coordinates, shape (3, n, states).
    module subroutine collective_states(self, frame, values, gradients, stat, errmsg)
      class(seams_collective), intent(inout) :: self
      class(seams_frame), intent(in) :: frame
      real(seams_real), allocatable, target, intent(out) :: values(:)
      real(seams_real), allocatable, target, intent(out), optional :: gradients(:, :, :)
      integer(seams_int), intent(out), optional :: stat
      character(len=:), allocatable, intent(out), optional :: errmsg
    end subroutine
  end interface

contains

  !> Share the C frame. The last finalizer destroys it.
  subroutine frame_assign(lhs, rhs)
    type(seams_frame), intent(inout) :: lhs
    type(seams_frame), intent(in) :: rhs
    call handle_share(lhs%box, rhs%box)
  end subroutine frame_assign

  !> Release this owner's reference to the frame.
  subroutine frame_final(self)
    type(seams_frame), intent(inout) :: self
    call handle_release(self%box)
  end subroutine frame_final

  !> Release this owner's reference to the frame.
  subroutine frame_close(self)
    class(seams_frame), intent(inout) :: self
    call handle_release(self%box)
  end subroutine frame_close

  !> Share the neighbour list.
  subroutine neighbour_assign(lhs, rhs)
    type(seams_neighbours), intent(inout) :: lhs
    type(seams_neighbours), intent(in) :: rhs
    call handle_share(lhs%box, rhs%box)
  end subroutine neighbour_assign

  !> Release this owner's reference to the neighbour list.
  subroutine neighbour_final(self)
    type(seams_neighbours), intent(inout) :: self
    call handle_release(self%box)
  end subroutine neighbour_final

  !> Release this owner's reference to the neighbour list.
  subroutine neighbour_close(self)
    class(seams_neighbours), intent(inout) :: self
    call handle_release(self%box)
  end subroutine neighbour_close

  !> Share the ring set and its maximum depth.
  subroutine ring_assign(lhs, rhs)
    type(seams_rings), intent(inout) :: lhs
    type(seams_rings), intent(in) :: rhs
    call handle_share(lhs%box, rhs%box)
    if (associated(rhs%box)) then
      lhs%max_depth = rhs%max_depth
    else
      lhs%max_depth = 0_seams_int
    end if
  end subroutine ring_assign

  !> Release this owner's reference to the ring set.
  subroutine ring_final(self)
    type(seams_rings), intent(inout) :: self
    call handle_release(self%box)
  end subroutine ring_final

  !> Release this owner's reference to the ring set.
  subroutine ring_close(self)
    class(seams_rings), intent(inout) :: self
    call handle_release(self%box)
  end subroutine ring_close

  !> Share the cage set and the atom count it was built for.
  subroutine cage_assign(lhs, rhs)
    type(seams_cages), intent(inout) :: lhs
    type(seams_cages), intent(in) :: rhs
    call handle_share(lhs%box, rhs%box)
    if (associated(rhs%box)) then
      lhs%natoms = rhs%natoms
    else
      lhs%natoms = 0_seams_int
    end if
  end subroutine cage_assign

  !> Release this owner's reference to the cage set.
  subroutine cage_final(self)
    type(seams_cages), intent(inout) :: self
    call handle_release(self%box)
  end subroutine cage_final

  !> Release this owner's reference to the cage set.
  subroutine cage_close(self)
    class(seams_cages), intent(inout) :: self
    call handle_release(self%box)
  end subroutine cage_close

  !> Share the fingerprint.
  subroutine topo_assign(lhs, rhs)
    type(seams_topo), intent(inout) :: lhs
    type(seams_topo), intent(in) :: rhs
    call handle_share(lhs%box, rhs%box)
  end subroutine topo_assign

  !> Release this owner's reference to the fingerprint.
  subroutine topo_final(self)
    type(seams_topo), intent(inout) :: self
    call handle_release(self%box)
  end subroutine topo_final

  !> Release this owner's reference to the fingerprint.
  subroutine topo_close(self)
    class(seams_topo), intent(inout) :: self
    call handle_release(self%box)
  end subroutine topo_close

  !> Share the brine front.
  subroutine brine_assign(lhs, rhs)
    type(seams_brine), intent(inout) :: lhs
    type(seams_brine), intent(in) :: rhs
    call handle_share(lhs%box, rhs%box)
  end subroutine brine_assign

  !> Release this owner's reference to the brine front.
  subroutine brine_final(self)
    type(seams_brine), intent(inout) :: self
    call handle_release(self%box)
  end subroutine brine_final

  !> Release this owner's reference to the brine front.
  subroutine brine_close(self)
    class(seams_brine), intent(inout) :: self
    call handle_release(self%box)
  end subroutine brine_close
  !> Share this owner's accumulator.
  subroutine hbond_lifetime_assign(lhs, rhs)
    type(seams_hbond_lifetime), intent(inout) :: lhs
    type(seams_hbond_lifetime), intent(in) :: rhs
    call handle_share(lhs%box, rhs%box)
  end subroutine hbond_lifetime_assign

  !> Release the accumulator when the last owner closes.
  subroutine hbond_lifetime_final(self)
    type(seams_hbond_lifetime), intent(inout) :: self
    call handle_release(self%box)
  end subroutine hbond_lifetime_final

  !> Release this owner's reference.
  subroutine hbond_lifetime_close(self)
    class(seams_hbond_lifetime), intent(inout) :: self
    call handle_release(self%box)
  end subroutine hbond_lifetime_close

  !> Share the handle of `rhs`.
  subroutine displacement_assign(lhs, rhs)
    type(seams_displacement), intent(inout) :: lhs
    type(seams_displacement), intent(in) :: rhs
    call handle_share(lhs%box, rhs%box)
  end subroutine displacement_assign

  !> Drop this owner. The last one frees the C object.
  subroutine displacement_final(self)
    type(seams_displacement), intent(inout) :: self
    call handle_release(self%box)
  end subroutine displacement_final

  !> Release the handle now.
  subroutine displacement_close(self)
    class(seams_displacement), intent(inout) :: self
    call handle_release(self%box)
  end subroutine displacement_close

  !> Share the handle of `rhs`.
  subroutine reorientation_assign(lhs, rhs)
    type(seams_reorientation), intent(inout) :: lhs
    type(seams_reorientation), intent(in) :: rhs
    call handle_share(lhs%box, rhs%box)
  end subroutine reorientation_assign

  !> Drop this owner. The last one frees the C object.
  subroutine reorientation_final(self)
    type(seams_reorientation), intent(inout) :: self
    call handle_release(self%box)
  end subroutine reorientation_final

  !> Release the handle now.
  subroutine reorientation_close(self)
    class(seams_reorientation), intent(inout) :: self
    call handle_release(self%box)
  end subroutine reorientation_close

  !> Share the handle of `rhs`.
  subroutine collective_assign(lhs, rhs)
    type(seams_collective), intent(inout) :: lhs
    type(seams_collective), intent(in) :: rhs
    call handle_share(lhs%box, rhs%box)
  end subroutine collective_assign

  !> Drop this owner. The last one frees the C object.
  subroutine collective_final(self)
    type(seams_collective), intent(inout) :: self
    call handle_release(self%box)
  end subroutine collective_final

  !> Release the handle now.
  subroutine collective_close(self)
    class(seams_collective), intent(inout) :: self
    call handle_release(self%box)
  end subroutine collective_close
end module seams
