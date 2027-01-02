! Copyright (c) d-SEAMS developers
!
!> Frames read back, molecules, paths, pores, local order and smooth collective
!! variables.
!!
!! A procedure asks the library how long its result is, allocates it and calls
!! again. Atoms count from one here and from zero in C. A failed call leaves the
!! allocatable results unallocated.
submodule (seams) seams_analyses
  use, intrinsic :: iso_c_binding, only: c_sizeof, c_int32_t, c_funloc
  use seams_kinds, only: c_ptr, c_null_ptr, c_associated, c_loc, c_int, c_double, c_f_pointer
  use seams_c, only: seams_system_count, seams_system_positions, seams_system_types, &
    seams_system_ids, seams_mols, seams_set_mols, seams_system_box, seams_system_set_positions, &
    seams_system_stage_positions, seams_system_set_hydrogen_frame, &
    seams_tetrahedral_order, SEAMS_TETRAHEDRAL_NEAREST_FOUR, SEAMS_TETRAHEDRAL_WITHIN_CUTOFF, seams_lsi, &
    seams_hbond_record, seams_hbond_edges, SEAMS_HBOND_EDGE_WITH_H, SEAMS_HBOND_EDGE_WITH_GEOMETRY, &
    seams_voronoi_view, seams_voronoi_find, seams_voronoi_find_radical, seams_voronoi_get_view, &
    seams_voronoi_destroy, seams_coverage, seams_density_fractional, seams_pore_frame, &
    c_pore_profiles => seams_pore_profiles, c_host_guest => seams_host_guest, &
    seams_molecule_centres, seams_molecule_dipoles, c_water_vectors => seams_water_vectors, &
    seams_rings_count, seams_rings_winding, seams_rings_chordless, seams_neighbours_count, &
    seams_msd_create, seams_msd_push, seams_msd_curve, seams_msd_fit, &
    seams_reorient_create, seams_reorient_push, seams_reorient_curve, seams_reorient_fit, &
    seams_traj_unwrap_positions, seams_traj_unwrap_centres, seams_orientation_order, &
    seams_switch_rational, seams_cv_create, seams_cv_rebuild, seams_cv_needs_rebuild, &
    seams_cv_topology, seams_cv_value, seams_cv_states, seams_cv_state_clause, &
    seams_quenched_analysis
  use seams_support, only: handle_acquire, check_status, open_raw, opt_real, opt_int, opt_flag, &
    pack_optional, pack_weights, zero_based, shape_ok, real_address, int_address, size_address, &
    optional_address, kind_displacement, kind_reorientation, kind_collective
  implicit none

  !> A structure after a quench, where the callback of the library finds it.
  type, bind(C) :: quenched_frame
    type(c_ptr) :: xyz, box
  end type quenched_frame

contains

  ! The frame.

  module procedure frame_positions
    type(c_ptr) :: raw
    integer(c_int) :: code
    integer :: n
    raw = stored_atoms(self%box, n, stat, errmsg)
    if (.not. c_associated(raw)) return
    allocate(xyz(3, n))
    code = seams_system_positions(raw, c_loc(xyz), size(xyz, kind=c_size_t))
    if (code /= SEAMS_OK) deallocate(xyz)
    call check_status(code, raw, stat, errmsg)
  end procedure frame_positions

  module procedure frame_types
    type(c_ptr) :: raw
    integer(c_int) :: code
    integer :: n
    raw = stored_atoms(self%box, n, stat, errmsg)
    if (.not. c_associated(raw)) return
    allocate(types(n))
    code = seams_system_types(raw, c_loc(types), int(n, c_size_t))
    if (code /= SEAMS_OK) deallocate(types)
    call check_status(code, raw, stat, errmsg)
  end procedure frame_types

  module procedure frame_ids
    type(c_ptr) :: raw
    integer(c_int) :: code
    integer :: n
    raw = stored_atoms(self%box, n, stat, errmsg)
    if (.not. c_associated(raw)) return
    allocate(ids(n))
    code = seams_system_ids(raw, ids, int(n, c_size_t))
    if (code /= SEAMS_OK) deallocate(ids)
    call check_status(code, raw, stat, errmsg)
  end procedure frame_ids

  module procedure frame_molecules
    type(c_ptr) :: raw
    integer(c_int) :: code
    integer :: n
    raw = stored_atoms(self%box, n, stat, errmsg)
    if (.not. c_associated(raw)) return
    allocate(molecules(n))
    code = seams_mols(raw, c_loc(molecules), int(n, c_size_t))
    if (code /= SEAMS_OK) deallocate(molecules)
    call check_status(code, raw, stat, errmsg)
  end procedure frame_molecules

  module procedure frame_cell
    type(c_ptr) :: raw
    integer(c_int) :: code
    box = 0.0_seams_real
    raw = open_raw(self%box, stat, errmsg, "frame")
    if (.not. c_associated(raw)) return
    code = seams_system_box(raw, c_loc(box), 9_c_size_t)
    call check_status(code, raw, stat, errmsg)
  end procedure frame_cell

  module procedure frame_set_positions
    type(c_ptr) :: raw, box_ptr
    integer(c_size_t) :: box_len
    integer(c_int) :: code
    raw = open_raw(self%box, stat, errmsg, "frame")
    if (.not. c_associated(raw)) return
    if (.not. shape_ok(xyz, stat, errmsg)) return
    call optional_address(box, box_ptr, box_len)
    code = seams_system_set_positions(raw, real_address(xyz, size(xyz, kind=c_size_t)), &
      size(xyz, 2, kind=c_size_t), box_ptr, box_len)
    call check_status(code, raw, stat, errmsg)
  end procedure frame_set_positions

  module procedure frame_set_molecules
    type(c_ptr) :: raw
    integer(c_size_t) :: n
    integer(c_int) :: code
    raw = open_raw(self%box, stat, errmsg, "frame")
    if (.not. c_associated(raw)) return
    n = size(molecules, kind=c_size_t)
    code = seams_set_mols(raw, int_address(molecules, n), n)
    call check_status(code, raw, stat, errmsg)
  end procedure frame_set_molecules

  module procedure frame_stage_positions
    type(c_ptr) :: raw
    raw = open_raw(self%box, stat, errmsg, "frame")
    if (.not. c_associated(raw)) return
    call check_status(seams_system_stage_positions(raw, opt_flag(enable, .false.)), raw, stat, errmsg)
  end procedure frame_stage_positions

  module procedure frame_set_hydrogen_frame
    type(c_ptr) :: raw, heavy(3), hydrogen(3)
    integer(c_int), allocatable, target :: heavy_type(:), heavy_id(:), heavy_mol(:)
    integer(c_int), allocatable, target :: hydrogen_type(:), hydrogen_id(:), hydrogen_mol(:)
    integer(c_int) :: code
    integer :: n_heavy, n_hydrogen
    raw = open_raw(self%box, stat, errmsg, "frame")
    if (.not. c_associated(raw)) return
    if (.not. shape_ok(heavy_xyz, stat, errmsg)) return
    if (.not. shape_ok(hydrogen_xyz, stat, errmsg)) return
    n_heavy = size(heavy_xyz, 2)
    n_hydrogen = size(hydrogen_xyz, 2)
    if (.not. pack_optional(n_heavy, heavy_types, heavy_type, heavy(1), stat, errmsg, "heavy_types")) return
    if (.not. pack_optional(n_heavy, heavy_ids, heavy_id, heavy(2), stat, errmsg, "heavy_ids")) return
    if (.not. pack_optional(n_heavy, heavy_molecules, heavy_mol, heavy(3), stat, errmsg, "heavy_molecules")) return
    if (.not. pack_optional(n_hydrogen, hydrogen_types, hydrogen_type, hydrogen(1), stat, errmsg, &
      "hydrogen_types")) return
    if (.not. pack_optional(n_hydrogen, hydrogen_ids, hydrogen_id, hydrogen(2), stat, errmsg, "hydrogen_ids")) return
    if (.not. pack_optional(n_hydrogen, hydrogen_molecules, hydrogen_mol, hydrogen(3), stat, errmsg, &
      "hydrogen_molecules")) return
    code = seams_system_set_hydrogen_frame(raw, &
      real_address(heavy_xyz, size(heavy_xyz, kind=c_size_t)), int(n_heavy, c_size_t), &
      heavy(1), heavy(2), heavy(3), &
      real_address(hydrogen_xyz, size(hydrogen_xyz, kind=c_size_t)), int(n_hydrogen, c_size_t), &
      hydrogen(1), hydrogen(2), hydrogen(3), c_loc(box), 9_c_size_t)
    call check_status(code, raw, stat, errmsg)
  end procedure frame_set_hydrogen_frame

  ! Local order.

  module procedure frame_tetrahedral_order
    call local_order(self%box, .false., cutoff, centres, partners, q, stat, errmsg)
  end procedure frame_tetrahedral_order

  module procedure frame_local_structure_index
    call local_order(self%box, .true., cutoff, centres, partners, lsi, stat, errmsg)
  end procedure frame_local_structure_index

  ! Hydrogen bonds, cells and rings.

  module procedure frame_hydrogen_bonds
    type(c_ptr) :: raw
    type(seams_hbond_record), allocatable, target :: records(:)
    integer(c_size_t) :: n, written
    integer(c_int) :: code, fields
    raw = open_raw(self%box, stat, errmsg, "frame")
    if (.not. c_associated(raw)) return
    fields = ior(SEAMS_HBOND_EDGE_WITH_H, SEAMS_HBOND_EDGE_WITH_GEOMETRY)
    code = seams_hbond_edges(raw, opt_real(cutoff, 3.5_seams_real), opt_int(oxygen_type, 1_seams_int), &
      opt_int(hydrogen_type, 2_seams_int), opt_real(dist, 2.42_seams_real), &
      opt_real(angle, 30.0_seams_real), fields, c_null_ptr, 0_c_size_t, n)
    if (code /= SEAMS_OK) then
      call check_status(code, raw, stat, errmsg)
      return
    end if
    allocate(records(n))
    if (n > 0) then
      ! The library reads the length of a record from its first field.
      records%size = int(c_sizeof(records(1)), c_int32_t)
      code = seams_hbond_edges(raw, opt_real(cutoff, 3.5_seams_real), opt_int(oxygen_type, 1_seams_int), &
        opt_int(hydrogen_type, 2_seams_int), opt_real(dist, 2.42_seams_real), &
        opt_real(angle, 30.0_seams_real), fields, c_loc(records(1)), n, written)
    end if
    if (code == SEAMS_OK) then
      allocate(bonds(n))
      bonds%donor = records%donor + 1
      bonds%acceptor = records%acceptor + 1
      bonds%hydrogen = records%hydrogen + 1
      bonds%distance = records%d_da
      bonds%angle = records%angle
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure frame_hydrogen_bonds

  module procedure frame_quenched_census
    type(c_ptr) :: raw
    type(quenched_frame), target :: frame
    integer(seams_int), allocatable, target :: labels(:, :), rings(:, :)
    integer(seams_int), target :: counts(9, 2)
    integer(c_int) :: code, bonds(2), other_bonds, other_rings, other_labels, largest
    integer(c_size_t) :: n, sizes, box_len
    if (present(changed_labels)) changed_labels = 0_seams_int
    if (present(changed_rings)) changed_rings = 0_seams_int
    if (present(changed_bonds)) changed_bonds = 0_seams_int
    raw = open_raw(self%box, stat, errmsg, "frame")
    if (.not. c_associated(raw)) return
    if (.not. shape_ok(quenched, stat, errmsg)) return
    n = int(seams_system_count(raw), c_size_t)
    if (size(quenched, 2, kind=c_size_t) /= n) then
      call check_status(int(SEAMS_ERR_ARG, c_int), c_null_ptr, stat, errmsg, &
        "quenched must have one column for each atom")
      return
    end if
    largest = opt_int(max_depth, 6_seams_int)
    sizes = int(max(largest, 0_c_int), c_size_t) + 1
    allocate(labels(max(n, 1_c_size_t), 2), rings(0:sizes - 1, 2))
    frame%xyz = real_address(quenched, size(quenched, kind=c_size_t))
    call optional_address(box, frame%box, box_len)
    code = seams_quenched_analysis(raw, c_funloc(copy_quenched), c_loc(frame), &
      opt_real(cutoff, 3.5_seams_real), opt_int(typ, 0_seams_int), opt_int(graph, SEAMS_GRAPH_CUTOFF), &
      largest, opt_int(oxygen_type, 1_seams_int), opt_int(hydrogen_type, 2_seams_int), &
      opt_real(dist, 2.42_seams_real), opt_real(angle, 30.0_seams_real), c_loc(labels(1, 1)), n, &
      c_loc(labels(1, 2)), n, c_loc(counts(1, 1)), c_loc(counts(1, 2)), c_loc(rings(0, 1)), &
      c_loc(rings(0, 2)), sizes, bonds(1), bonds(2), other_bonds, other_rings, other_labels)
    if (code == SEAMS_OK) then
      before%labels = labels(:n, 1)
      after%labels = labels(:n, 2)
      allocate(before%rings(0:largest), source=rings(:, 1))
      allocate(after%rings(0:largest), source=rings(:, 2))
      before%counts = counts(:, 1)
      after%counts = counts(:, 2)
      before%hydrogen_bonds = bonds(1)
      after%hydrogen_bonds = bonds(2)
      if (present(changed_labels)) changed_labels = other_labels
      if (present(changed_rings)) changed_rings = other_rings
      if (present(changed_bonds)) changed_bonds = other_bonds
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure frame_quenched_census

  !> Give the library the structure after the quench.
  function copy_quenched(xyz, n, box, box_len, xyz_out, xyz_out_len, box_out, box_out_len, given) &
      result(code) bind(C)
    type(c_ptr), value :: xyz, box, xyz_out, box_out, given
    integer(c_size_t), value :: n, box_len, xyz_out_len, box_out_len
    integer(c_int) :: code
    type(quenched_frame), pointer :: frame
    real(c_double), pointer :: from(:), to(:)
    call c_f_pointer(given, frame)
    if (xyz_out_len > 0) then
      call c_f_pointer(frame%xyz, from, [xyz_out_len])
      call c_f_pointer(xyz_out, to, [xyz_out_len])
      to = from
    end if
    if (c_associated(frame%box) .and. c_associated(box_out)) then
      call c_f_pointer(frame%box, from, [box_out_len])
      call c_f_pointer(box_out, to, [box_out_len])
      to = from
    end if
    code = SEAMS_OK
  end function copy_quenched

  module procedure frame_voronoi
    type(c_ptr) :: raw, made
    integer(c_int) :: code
    raw = open_raw(self%box, stat, errmsg, "frame")
    if (.not. c_associated(raw)) return
    code = seams_voronoi_find(raw, opt_real(seed_radius, 0.0_seams_real), made)
    call take_cells(code, raw, made, cells, stat, errmsg)
  end procedure frame_voronoi

  module procedure frame_voronoi_radical
    type(c_ptr) :: raw, made
    integer(c_size_t) :: n
    integer(c_int) :: code
    raw = open_raw(self%box, stat, errmsg, "frame")
    if (.not. c_associated(raw)) return
    n = size(radii, kind=c_size_t)
    code = seams_voronoi_find_radical(raw, real_address(radii, n), n, opt_real(seed_radius, 0.0_seams_real), made)
    call take_cells(code, raw, made, cells, stat, errmsg)
  end procedure frame_voronoi_radical

  module procedure frame_ring_coverage
    type(c_ptr) :: raw
    integer(c_int) :: code
    xy = 0.0_seams_real
    xz = 0.0_seams_real
    yz = 0.0_seams_real
    raw = open_raw(self%box, stat, errmsg, "frame")
    if (.not. c_associated(raw)) return
    code = seams_coverage(raw, opt_real(cutoff, 3.5_seams_real), opt_int(typ, 0_seams_int), &
      opt_int(max_depth, 6_seams_int), xy, xz, yz)
    call check_status(code, raw, stat, errmsg)
  end procedure frame_ring_coverage

  module procedure ring_winding
    type(c_ptr) :: raw
    integer(c_int), allocatable, target :: closed(:)
    integer(c_size_t) :: n
    integer(c_int) :: code
    raw = open_raw(self%box, stat, errmsg, "rings")
    if (.not. c_associated(raw)) return
    n = int(seams_rings_count(raw), c_size_t)
    allocate(winding(n), closed(n))
    code = SEAMS_OK
    if (n > 0) code = seams_rings_winding(raw, axis_of(edge, 0_seams_int), c_loc(winding), n, c_loc(closed), n)
    if (code /= SEAMS_OK) then
      deallocate(winding)
    else if (present(contractible)) then
      contractible = closed /= 0
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure ring_winding

  module procedure neighbour_chordless
    type(c_ptr) :: raw, per_atom_ptr
    integer(c_size_t) :: n, per_atom_len, places
    integer(c_int) :: code
    raw = open_raw(self%box, stat, errmsg, "neighbours")
    if (.not. c_associated(raw)) return
    per_atom_ptr = c_null_ptr
    per_atom_len = 0_c_size_t
    if (present(per_atom)) then
      allocate(per_atom(seams_neighbours_count(raw)))
      per_atom_len = size(per_atom, kind=c_size_t)
      per_atom_ptr = int_address(per_atom, per_atom_len)
    end if
    code = seams_rings_chordless(raw, int(length, c_int), c_null_ptr, 0_c_size_t, n, per_atom_ptr, per_atom_len)
    if (code == SEAMS_OK) then
      allocate(cycles(length, n))
      places = size(cycles, kind=c_size_t)
      if (places > 0) code = seams_rings_chordless(raw, int(length, c_int), c_loc(cycles), places, n, &
        c_null_ptr, 0_c_size_t)
      if (code == SEAMS_OK) then
        cycles = cycles + 1
      else
        deallocate(cycles)
      end if
    end if
    if (code /= SEAMS_OK .and. present(per_atom)) deallocate(per_atom)
    call check_status(code, raw, stat, errmsg)
  end procedure neighbour_chordless

  ! Densities, pores and guests.

  module procedure frame_density_profile
    type(c_ptr) :: raw, columns(4), direction_ptr, mass_ptr
    type(seams_profile) :: nothing
    real(seams_real), allocatable, target :: weights(:)
    integer(c_size_t) :: direction_len, mass_len, cap, made
    integer(c_int) :: code, n_bins
    integer :: n
    raw = stored_atoms(self%box, n, stat, errmsg)
    if (.not. c_associated(raw)) return
    if (.not. pack_weights(n, masses, weights, mass_ptr, mass_len, stat, errmsg, "masses")) return
    call optional_address(direction, direction_ptr, direction_len)
    n_bins = opt_int(bins, 100_seams_int)
    call make_profile(n_bins, profile, columns, cap)
    code = seams_density_fractional(raw, opt_int(typ, 0_seams_int), n_bins, axis_of(edge, 3_seams_int), &
      direction_ptr, direction_len, opt_real(origin, 0.0_seams_real), mass_ptr, mass_len, &
      columns(1), columns(2), columns(3), columns(4), cap, made)
    if (code /= SEAMS_OK) profile = nothing
    call check_status(code, raw, stat, errmsg)
  end procedure frame_density_profile

  module procedure frame_pore
    type(c_ptr) :: raw, direction_ptr, centre_ptr
    integer(c_size_t) :: direction_len, centre_len
    integer(c_int) :: code, axis
    raw = open_raw(self%box, stat, errmsg, "frame")
    if (.not. c_associated(raw)) return
    call optional_address(direction, direction_ptr, direction_len)
    call optional_address(centre, centre_ptr, centre_len)
    code = seams_pore_frame(raw, opt_int(framework_type, 0_seams_int), axis_of(edge, 0_seams_int), &
      direction_ptr, direction_len, centre_ptr, centre_len, &
      c_loc(pore%axis), c_loc(pore%centre), c_loc(pore%fractional_centre), axis)
    if (code == SEAMS_OK) pore%edge = axis + 1
    call check_status(code, raw, stat, errmsg)
  end procedure frame_pore

  module procedure frame_pore_profiles
    type(c_ptr) :: raw, direction_ptr, centre_ptr, mass_ptr, radial(4), azimuthal(4), axial(4)
    type(seams_pore_profiles) :: nothing
    real(seams_real), allocatable, target :: weights(:)
    integer(c_size_t) :: direction_len, centre_len, mass_len, caps(3), made(3)
    integer(c_int) :: code, n_bins(3)
    integer :: n
    raw = stored_atoms(self%box, n, stat, errmsg)
    if (.not. c_associated(raw)) return
    if (.not. pack_weights(n, masses, weights, mass_ptr, mass_len, stat, errmsg, "masses")) return
    call optional_address(direction, direction_ptr, direction_len)
    call optional_address(centre, centre_ptr, centre_len)
    n_bins = [50_c_int, 36_c_int, 50_c_int]
    if (present(bins)) n_bins = bins
    call make_profile(n_bins(1), profiles%radial, radial, caps(1))
    call make_profile(n_bins(2), profiles%azimuthal, azimuthal, caps(2))
    call make_profile(n_bins(3), profiles%axial, axial, caps(3))
    code = c_pore_profiles(raw, opt_int(typ, 0_seams_int), n_bins(1), n_bins(2), n_bins(3), &
      opt_real(r_max, 0.0_seams_real), axis_of(edge, 0_seams_int), direction_ptr, direction_len, &
      centre_ptr, centre_len, opt_int(framework_type, 0_seams_int), opt_real(origin, 0.0_seams_real), &
      mass_ptr, mass_len, &
      radial(1), radial(2), radial(3), radial(4), caps(1), made(1), &
      azimuthal(1), azimuthal(2), azimuthal(3), azimuthal(4), caps(2), made(2), &
      axial(1), axial(2), axial(3), axial(4), caps(3), made(3))
    if (code /= SEAMS_OK) profiles = nothing
    call check_status(code, raw, stat, errmsg)
  end procedure frame_pore_profiles

  module procedure frame_host_guest
    type(c_ptr) :: raw
    type(seams_host_guest) :: nothing
    integer(c_size_t) :: n, species, contacts
    integer(c_int) :: code, framework
    real(c_double) :: reach
    raw = open_raw(self%box, stat, errmsg, "frame")
    if (.not. c_associated(raw)) return
    framework = opt_int(framework_type, 0_seams_int)
    reach = opt_real(cutoff, 5.0_seams_real)
    code = c_host_guest(raw, int(guest_type, c_int), framework, reach, c_null_ptr, c_null_ptr, c_null_ptr, &
      c_null_ptr, 0_c_size_t, n, c_null_ptr, 0_c_size_t, species, c_null_ptr, 0_c_size_t)
    if (code == SEAMS_OK) then
      allocate(found%guests(n), found%nearest(n), found%distance(n), found%types(species), &
        found%contacts(species, n))
      contacts = size(found%contacts, kind=c_size_t)
      if (n > 0) code = c_host_guest(raw, int(guest_type, c_int), framework, reach, &
        c_loc(found%guests), c_loc(found%nearest), c_null_ptr, c_loc(found%distance), n, n, &
        int_address(found%types, species), species, species, int_address(found%contacts, contacts), contacts)
      if (code == SEAMS_OK) then
        found%guests = found%guests + 1
        found%nearest = found%nearest + 1
      else
        found = nothing
      end if
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure frame_host_guest

  ! Molecules.

  module procedure frame_molecule_centres
    type(c_ptr) :: raw, id_ptr, mass_ptr
    integer(c_int), allocatable, target :: names(:)
    real(seams_real), allocatable, target :: weights(:)
    integer(c_size_t) :: id_len, mass_len, n_mols, cap
    integer(c_int) :: code
    integer :: n
    raw = stored_atoms(self%box, n, stat, errmsg)
    if (.not. c_associated(raw)) return
    if (.not. pack_optional(n, ids, names, id_ptr, stat, errmsg, "ids")) return
    if (.not. pack_weights(n, masses, weights, mass_ptr, mass_len, stat, errmsg, "masses")) return
    id_len = merge(int(n, c_size_t), 0_c_size_t, present(ids))
    code = seams_molecule_centres(raw, id_ptr, id_len, mass_ptr, mass_len, c_null_ptr, c_null_ptr, &
      0_c_size_t, n_mols)
    if (code == SEAMS_OK) then
      cap = n_mols
      allocate(molecules(cap), centres(3, cap))
      if (cap > 0) code = seams_molecule_centres(raw, id_ptr, id_len, mass_ptr, mass_len, &
        c_loc(molecules), c_loc(centres), cap, n_mols)
      if (code /= SEAMS_OK) deallocate(molecules, centres)
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure frame_molecule_centres

  module procedure frame_molecule_dipoles
    type(c_ptr) :: raw, id_ptr, charge_ptr
    integer(c_int), allocatable, target :: names(:)
    real(seams_real), allocatable, target :: weights(:)
    integer(c_size_t) :: id_len, charge_len, n_mols, cap
    integer(c_int) :: code
    integer :: n
    raw = stored_atoms(self%box, n, stat, errmsg)
    if (.not. c_associated(raw)) return
    if (.not. pack_optional(n, ids, names, id_ptr, stat, errmsg, "ids")) return
    if (.not. pack_weights(n, charges, weights, charge_ptr, charge_len, stat, errmsg, "charges")) return
    id_len = merge(int(n, c_size_t), 0_c_size_t, present(ids))
    code = seams_molecule_dipoles(raw, id_ptr, id_len, charge_ptr, charge_len, c_null_ptr, c_null_ptr, &
      c_null_ptr, 0_c_size_t, n_mols)
    if (code == SEAMS_OK) then
      cap = n_mols
      allocate(molecules(cap), dipoles(3, cap), directions(3, cap))
      if (cap > 0) code = seams_molecule_dipoles(raw, id_ptr, id_len, charge_ptr, charge_len, &
        c_loc(molecules), c_loc(dipoles), c_loc(directions), cap, n_mols)
      if (code /= SEAMS_OK) deallocate(molecules, dipoles, directions)
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure frame_molecule_dipoles

  module procedure frame_water_vectors
    type(c_ptr) :: raw
    type(seams_water_vectors) :: nothing
    integer(c_size_t) :: n, cap
    integer(c_int) :: code, oxygen, hydrogen
    raw = open_raw(self%box, stat, errmsg, "frame")
    if (.not. c_associated(raw)) return
    oxygen = opt_int(oxygen_type, 1_seams_int)
    hydrogen = opt_int(hydrogen_type, 2_seams_int)
    code = c_water_vectors(raw, oxygen, hydrogen, c_null_ptr, c_null_ptr, c_null_ptr, c_null_ptr, &
      c_null_ptr, 0_c_size_t, n)
    if (code == SEAMS_OK) then
      cap = n
      allocate(water%molecules(cap), water%oh_mid(3, cap), water%bisector(3, cap), water%hh(3, cap), &
        water%hh_unit(3, cap))
      if (cap > 0) code = c_water_vectors(raw, oxygen, hydrogen, c_loc(water%molecules), c_loc(water%oh_mid), &
        c_loc(water%bisector), c_loc(water%hh), c_loc(water%hh_unit), cap, n)
      if (code /= SEAMS_OK) water = nothing
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure frame_water_vectors

  ! Displacement and reorientation.

  module procedure new_displacement
    type(c_ptr) :: raw
    real(seams_real), target :: along(3)
    integer(c_int) :: code
    if (.not. counts_ok(n, max_lag, origin_stride, stat, errmsg)) return
    along = [0.0_seams_real, 0.0_seams_real, 1.0_seams_real]
    if (present(axis)) along = axis
    code = seams_msd_create(int(n, c_size_t), int(opt_int(max_lag, 0_seams_int), c_size_t), &
      int(opt_int(origin_stride, 1_seams_int), c_size_t), opt_real(dt, 1.0_seams_real), c_loc(along), raw)
    if (code == SEAMS_OK) call handle_acquire(self%box, raw, kind_displacement)
    call check_status(code, c_null_ptr, stat, errmsg)
  end procedure new_displacement

  module procedure displacement_push
    type(c_ptr) :: raw, box_ptr
    integer(c_size_t) :: box_len
    integer(c_int) :: code
    raw = open_raw(self%box, stat, errmsg, "displacement")
    if (.not. c_associated(raw)) return
    if (.not. shape_ok(xyz, stat, errmsg)) return
    call optional_address(box, box_ptr, box_len)
    code = seams_msd_push(raw, real_address(xyz, size(xyz, kind=c_size_t)), size(xyz, 2, kind=c_size_t), &
      box_ptr, box_len)
    call check_status(code, raw, stat, errmsg)
  end procedure displacement_push

  module procedure displacement_curve
    type(c_ptr) :: raw, origin_ptr
    integer(c_size_t) :: n, cap
    integer(c_int) :: code
    raw = open_raw(self%box, stat, errmsg, "displacement")
    if (.not. c_associated(raw)) return
    code = seams_msd_curve(raw, c_null_ptr, c_null_ptr, c_null_ptr, c_null_ptr, c_null_ptr, 0_c_size_t, n)
    if (code == SEAMS_OK) then
      cap = n
      allocate(time(cap), total(cap), axial(cap), lateral(cap))
      origin_ptr = c_null_ptr
      if (present(origins)) then
        allocate(origins(cap))
        origin_ptr = size_address(origins, cap)
      end if
      if (cap > 0) code = seams_msd_curve(raw, c_loc(time), c_loc(total), c_loc(axial), c_loc(lateral), &
        origin_ptr, cap, n)
      if (code /= SEAMS_OK) then
        deallocate(time, total, axial, lateral)
        if (present(origins)) deallocate(origins)
      end if
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure displacement_curve

  module procedure displacement_fit
    type(c_ptr) :: raw
    integer(c_int) :: code
    real(c_double) :: all_ways, along, across, power
    total = 0.0_seams_real
    if (present(axial)) axial = 0.0_seams_real
    if (present(lateral)) lateral = 0.0_seams_real
    if (present(exponent)) exponent = 0.0_seams_real
    raw = open_raw(self%box, stat, errmsg, "displacement")
    if (.not. c_associated(raw)) return
    code = seams_msd_fit(raw, opt_real(t_start, 0.0_seams_real), opt_real(t_end, 0.0_seams_real), &
      all_ways, along, across, power)
    if (code == SEAMS_OK) then
      total = all_ways
      if (present(axial)) axial = along
      if (present(lateral)) lateral = across
      if (present(exponent)) exponent = power
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure displacement_fit

  module procedure new_reorientation
    type(c_ptr) :: raw
    integer(c_int) :: code
    if (.not. counts_ok(n, max_lag, origin_stride, stat, errmsg)) return
    code = seams_reorient_create(int(n, c_size_t), int(opt_int(max_lag, 0_seams_int), c_size_t), &
      int(opt_int(origin_stride, 1_seams_int), c_size_t), opt_real(dt, 1.0_seams_real), raw)
    if (code == SEAMS_OK) call handle_acquire(self%box, raw, kind_reorientation)
    call check_status(code, c_null_ptr, stat, errmsg)
  end procedure new_reorientation

  module procedure reorientation_push
    type(c_ptr) :: raw
    integer(c_int) :: code
    raw = open_raw(self%box, stat, errmsg, "reorientation")
    if (.not. c_associated(raw)) return
    if (.not. shape_ok(vectors, stat, errmsg)) return
    code = seams_reorient_push(raw, real_address(vectors, size(vectors, kind=c_size_t)), &
      size(vectors, 2, kind=c_size_t))
    call check_status(code, raw, stat, errmsg)
  end procedure reorientation_push

  module procedure reorientation_curve
    type(c_ptr) :: raw, origin_ptr
    integer(c_size_t) :: n, cap
    integer(c_int) :: code
    raw = open_raw(self%box, stat, errmsg, "reorientation")
    if (.not. c_associated(raw)) return
    code = seams_reorient_curve(raw, c_null_ptr, c_null_ptr, c_null_ptr, c_null_ptr, 0_c_size_t, n)
    if (code == SEAMS_OK) then
      cap = n
      allocate(time(cap), c1(cap), c2(cap))
      origin_ptr = c_null_ptr
      if (present(origins)) then
        allocate(origins(cap))
        origin_ptr = size_address(origins, cap)
      end if
      if (cap > 0) code = seams_reorient_curve(raw, c_loc(time), c_loc(c1), c_loc(c2), origin_ptr, cap, n)
      if (code /= SEAMS_OK) then
        deallocate(time, c1, c2)
        if (present(origins)) deallocate(origins)
      end if
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure reorientation_curve

  module procedure reorientation_fit
    type(c_ptr) :: raw
    integer(c_int) :: code
    real(c_double) :: times(4)
    c1_integral = 0.0_seams_real
    c1_exponential = 0.0_seams_real
    c2_integral = 0.0_seams_real
    c2_exponential = 0.0_seams_real
    raw = open_raw(self%box, stat, errmsg, "reorientation")
    if (.not. c_associated(raw)) return
    code = seams_reorient_fit(raw, opt_real(t_start, 0.0_seams_real), opt_real(t_end, 0.0_seams_real), &
      times(1), times(2), times(3), times(4))
    if (code == SEAMS_OK) then
      c1_integral = times(1)
      c1_exponential = times(2)
      c2_integral = times(3)
      c2_exponential = times(4)
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure reorientation_fit

  module procedure unwrap_positions
    integer(c_size_t) :: places
    integer(c_int) :: code
    if (.not. frames_ok(xyz, boxes, stat, errmsg)) return
    allocate(unwrapped(3, size(xyz, 2), size(xyz, 3)))
    places = size(xyz, kind=c_size_t)
    code = seams_traj_unwrap_positions(c_loc(xyz), size(xyz, 3, kind=c_size_t), size(xyz, 2, kind=c_size_t), &
      c_loc(boxes), size(boxes, 2, kind=c_size_t), c_loc(unwrapped), places)
    if (code /= SEAMS_OK) deallocate(unwrapped)
    call check_status(code, c_null_ptr, stat, errmsg)
  end procedure unwrap_positions

  module procedure unwrap_centres
    type(c_ptr) :: id_ptr, mass_ptr
    integer(c_int), allocatable, target :: names(:)
    real(seams_real), allocatable, target :: weights(:)
    integer(c_size_t) :: mass_len, n_frames, n_atoms, n_boxes, n_mols, cap
    integer(c_int) :: code
    integer :: n
    if (.not. frames_ok(xyz, boxes, stat, errmsg)) return
    n = size(xyz, 2)
    if (.not. pack_optional(n, ids, names, id_ptr, stat, errmsg, "ids")) return
    if (.not. pack_weights(n, masses, weights, mass_ptr, mass_len, stat, errmsg, "masses")) return
    n_atoms = int(n, c_size_t)
    n_frames = size(xyz, 3, kind=c_size_t)
    n_boxes = size(boxes, 2, kind=c_size_t)
    code = seams_traj_unwrap_centres(c_loc(xyz), n_frames, n_atoms, c_loc(boxes), n_boxes, id_ptr, n_atoms, &
      mass_ptr, mass_len, c_null_ptr, 0_c_size_t, c_null_ptr, 0_c_size_t, n_mols)
    if (code == SEAMS_OK) then
      cap = n_mols
      allocate(molecules(cap), centres(3, cap, n_frames))
      code = seams_traj_unwrap_centres(c_loc(xyz), n_frames, n_atoms, c_loc(boxes), n_boxes, id_ptr, n_atoms, &
        mass_ptr, mass_len, int_address(molecules, cap), cap, &
        real_address(centres, size(centres, kind=c_size_t)), size(centres, kind=c_size_t), n_mols)
      if (code /= SEAMS_OK) deallocate(molecules, centres)
    end if
    call check_status(code, c_null_ptr, stat, errmsg)
  end procedure unwrap_centres

  module procedure orientation_order
    integer(c_size_t) :: n
    integer(c_int) :: code
    real(c_double) :: first, second
    if (present(mean_p1)) mean_p1 = 0.0_seams_real
    if (present(mean_p2)) mean_p2 = 0.0_seams_real
    if (.not. shape_ok(vectors, stat, errmsg)) return
    n = size(vectors, 2, kind=c_size_t)
    allocate(cos_theta(n), p2(n))
    code = seams_orientation_order(real_address(vectors, 3_c_size_t*n), n, c_loc(axis), &
      real_address(cos_theta, n), real_address(p2, n), n, first, second)
    if (code == SEAMS_OK) then
      if (present(mean_p1)) mean_p1 = first
      if (present(mean_p2)) mean_p2 = second
    else
      deallocate(cos_theta, p2)
    end if
    call check_status(code, c_null_ptr, stat, errmsg)
  end procedure orientation_order

  ! Smooth collective variables.

  module procedure switch_value
    type(c_ptr) :: slope_ptr
    integer(c_int) :: code
    real(c_double) :: s
    weight = 0.0_seams_real
    slope_ptr = c_null_ptr
    if (present(slope)) then
      slope = 0.0_seams_real
      slope_ptr = c_loc(slope)
    end if
    code = seams_switch_rational(r, self%r0, self%d0, self%n, self%m, self%d_on, self%d_max, s, slope_ptr)
    if (code == SEAMS_OK) weight = s
    call check_status(code, c_null_ptr, stat, errmsg)
  end procedure switch_value

  module procedure new_collective
    type(c_ptr) :: raw
    type(seams_switch) :: weight
    integer(c_int) :: code
    if (present(bond)) weight = bond
    code = seams_cv_create(weight%r0, weight%d0, weight%n, weight%m, weight%d_on, weight%d_max, &
      opt_int(max_ring, 6_seams_int), raw)
    if (code == SEAMS_OK) call handle_acquire(self%box, raw, kind_collective)
    call check_status(code, c_null_ptr, stat, errmsg)
  end procedure new_collective

  module procedure collective_rebuild
    type(c_ptr) :: raw, sys, atom_ptr
    integer(c_int), allocatable, target :: places(:)
    integer(c_size_t) :: n_atoms
    integer(c_int) :: code
    integer :: n
    raw = open_raw(self%box, stat, errmsg, "collective variables")
    if (.not. c_associated(raw)) return
    sys = stored_atoms(frame%box, n, stat, errmsg)
    if (.not. c_associated(sys)) return
    if (.not. zero_based(n, atoms, places, atom_ptr, n_atoms, stat, errmsg, "atoms")) return
    if (.not. names_an_atom(present(atoms), n_atoms, stat, errmsg, "atoms")) return
    code = seams_cv_rebuild(raw, sys, opt_int(typ, 0_seams_int), atom_ptr, n_atoms, opt_real(skin, 0.5_seams_real))
    call check_status(code, raw, stat, errmsg)
  end procedure collective_rebuild

  module procedure collective_needs_rebuild
    type(c_ptr) :: raw, sys
    integer(c_int) :: code, answer
    integer :: n
    stale = .true.
    raw = open_raw(self%box, stat, errmsg, "collective variables")
    if (.not. c_associated(raw)) return
    sys = stored_atoms(frame%box, n, stat, errmsg)
    if (.not. c_associated(sys)) return
    code = seams_cv_needs_rebuild(raw, sys, answer)
    if (code == SEAMS_OK) stale = answer /= 0
    call check_status(code, raw, stat, errmsg)
  end procedure collective_needs_rebuild

  module procedure collective_topology
    type(c_ptr) :: raw
    integer(c_size_t) :: n_bonds, n_rings, n_pairs
    integer(c_int) :: code
    bonds = 0_seams_int
    if (present(rings)) rings = 0_seams_int
    if (present(hexagon_pairs)) hexagon_pairs = 0_seams_int
    raw = open_raw(self%box, stat, errmsg, "collective variables")
    if (.not. c_associated(raw)) return
    code = seams_cv_topology(raw, n_bonds, n_rings, n_pairs)
    if (code == SEAMS_OK) then
      bonds = int(n_bonds, seams_int)
      if (present(rings)) rings = int(n_rings, seams_int)
      if (present(hexagon_pairs)) hexagon_pairs = int(n_pairs, seams_int)
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure collective_topology

  module procedure collective_value
    type(c_ptr) :: raw, sys, gradient_ptr
    integer(c_size_t) :: places
    integer(c_int) :: code
    integer :: n
    real(c_double) :: found
    value = 0.0_seams_real
    raw = open_raw(self%box, stat, errmsg, "collective variables")
    if (.not. c_associated(raw)) return
    sys = stored_atoms(frame%box, n, stat, errmsg)
    if (.not. c_associated(sys)) return
    gradient_ptr = c_null_ptr
    places = 0_c_size_t
    if (present(gradient)) then
      allocate(gradient(3, n))
      places = size(gradient, kind=c_size_t)
      gradient_ptr = c_loc(gradient)
    end if
    code = seams_cv_value(raw, sys, int(kind, c_int), variable_argument(kind, arg), found, gradient_ptr, places)
    if (code == SEAMS_OK) then
      value = found
    else if (present(gradient)) then
      deallocate(gradient)
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure collective_value

  module procedure collective_add_clause
    type(c_ptr) :: raw
    integer(c_int) :: code, place
    raw = open_raw(self%box, stat, errmsg, "collective variables")
    if (.not. c_associated(raw)) return
    if (state < 0 .or. state > self%box%states) then
      call check_status(SEAMS_ERR_RANGE, raw, stat, errmsg, "state is zero or the number of an open state")
      return
    end if
    place = state - 1
    if (state == 0) place = self%box%states
    code = seams_cv_state_clause(raw, place, int(kind, c_int), variable_argument(kind, arg), threshold, width, &
      opt_flag(above, .true.))
    if (code == SEAMS_OK) then
      state = place + 1
      self%box%states = max(self%box%states, int(state))
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure collective_add_clause

  module procedure collective_states
    type(c_ptr) :: raw, sys, gradient_ptr
    integer(c_size_t) :: n_states, cap, places
    integer(c_int) :: code
    integer :: n
    raw = open_raw(self%box, stat, errmsg, "collective variables")
    if (.not. c_associated(raw)) return
    sys = stored_atoms(frame%box, n, stat, errmsg)
    if (.not. c_associated(sys)) return
    code = seams_cv_states(raw, sys, c_null_ptr, 0_c_size_t, n_states, c_null_ptr, 0_c_size_t)
    if (code == SEAMS_OK) then
      cap = n_states
      allocate(values(cap))
      gradient_ptr = c_null_ptr
      places = 0_c_size_t
      if (present(gradients)) then
        allocate(gradients(3, n, cap))
        places = size(gradients, kind=c_size_t)
        gradient_ptr = real_address(gradients, places)
      end if
      if (cap > 0) code = seams_cv_states(raw, sys, c_loc(values), cap, n_states, gradient_ptr, places)
      if (code /= SEAMS_OK) then
        deallocate(values)
        if (present(gradients)) deallocate(gradients)
      end if
    end if
    call check_status(code, raw, stat, errmsg)
  end procedure collective_states

  ! Shared steps.

  !> The open frame and its number of atoms. Without atoms the result is a null
  !! pointer, and the reason is reported.
  function stored_atoms(box, natoms, stat, errmsg) result(raw)
    type(handle_box), pointer, intent(in) :: box
    integer, intent(out) :: natoms
    integer(seams_int), intent(out), optional :: stat
    character(len=:), allocatable, intent(out), optional :: errmsg
    type(c_ptr) :: raw
    natoms = 0
    raw = open_raw(box, stat, errmsg, "frame")
    if (.not. c_associated(raw)) return
    natoms = int(seams_system_count(raw))
    if (natoms > 0) return
    call check_status(SEAMS_ERR_STATE, raw, stat, errmsg, "the frame has no atoms")
    raw = c_null_ptr
  end function stored_atoms

  !> One value for each centre: the local structure index when `as_index` holds, and
  !! the tetrahedral order when it does not.
  subroutine local_order(box, as_index, cutoff, centres, partners, values, stat, errmsg)
    type(handle_box), pointer, intent(in) :: box
    logical, intent(in) :: as_index
    real(seams_real), intent(in), optional :: cutoff
    integer(seams_int), intent(in), optional :: centres(:), partners(:)
    real(seams_real), allocatable, target, intent(out) :: values(:)
    integer(seams_int), intent(out), optional :: stat
    character(len=:), allocatable, intent(out), optional :: errmsg
    type(c_ptr) :: raw, centre_ptr, partner_ptr
    integer(c_int), allocatable, target :: centre_places(:), partner_places(:)
    integer(c_size_t) :: n_centres, n_partners, n_values
    integer(c_int) :: code, shell
    integer :: n
    raw = stored_atoms(box, n, stat, errmsg)
    if (.not. c_associated(raw)) return
    if (.not. zero_based(n, centres, centre_places, centre_ptr, n_centres, stat, errmsg, "centres")) return
    if (.not. zero_based(n, partners, partner_places, partner_ptr, n_partners, stat, errmsg, "partners")) return
    if (.not. names_an_atom(present(partners), n_partners, stat, errmsg, "partners")) return
    n_values = merge(n_centres, int(n, c_size_t), present(centres))
    allocate(values(n_values))
    code = SEAMS_OK
    if (n_values > 0 .and. as_index) then
      code = seams_lsi(raw, centre_ptr, n_centres, partner_ptr, n_partners, opt_real(cutoff, 3.7_seams_real), &
        c_loc(values), n_values)
    else if (n_values > 0) then
      shell = merge(SEAMS_TETRAHEDRAL_WITHIN_CUTOFF, SEAMS_TETRAHEDRAL_NEAREST_FOUR, present(cutoff))
      code = seams_tetrahedral_order(raw, centre_ptr, n_centres, partner_ptr, n_partners, shell, &
        opt_real(cutoff, 0.0_seams_real), c_loc(values), n_values)
    end if
    if (code /= SEAMS_OK) deallocate(values)
    call check_status(code, raw, stat, errmsg)
  end subroutine local_order

  !> Whether a given selection has an atom. The C API reads an empty one as every atom.
  function names_an_atom(given, n, stat, errmsg, what) result(ok)
    logical, intent(in) :: given
    integer(c_size_t), intent(in) :: n
    integer(seams_int), intent(out), optional :: stat
    character(len=:), allocatable, intent(out), optional :: errmsg
    character(len=*), intent(in) :: what
    logical :: ok
    ok = n > 0 .or. .not. given
    if (.not. ok) call check_status(SEAMS_ERR_ARG, c_null_ptr, stat, errmsg, what//" names no atom")
  end function names_an_atom

  !> Copy the cells that `made` holds and free it. `code` is the status of their search.
  subroutine take_cells(code, raw, made, cells, stat, errmsg)
    integer(c_int), intent(in) :: code
    type(c_ptr), intent(in) :: raw, made
    type(seams_voronoi_geometry), intent(out) :: cells
    integer(seams_int), intent(out), optional :: stat
    character(len=:), allocatable, intent(out), optional :: errmsg
    type(seams_voronoi_view) :: view
    real(c_double), pointer :: reals(:), vertices(:, :)
    integer(c_size_t), pointer :: offsets(:)
    integer(c_int), pointer :: integers(:), shifts(:, :)
    integer(c_int) :: seen
    integer :: ns, nf, nv, alloc_status
    if (code /= SEAMS_OK) then
      call check_status(code, raw, stat, errmsg)
      return
    end if
    seen = seams_voronoi_get_view(made, view)
    if (seen /= SEAMS_OK) then
      call check_status(seen, made, stat, errmsg)
      call seams_voronoi_destroy(made)
      return
    end if
    if (max(view%n_sites, view%n_faces, view%n_vertices) >= int(huge(0), c_size_t)) then
      call seams_voronoi_destroy(made)
      call check_status(SEAMS_ERR_RANGE, raw, stat, errmsg, "Voronoi geometry exceeds Fortran array bounds")
      return
    end if
    ns = int(view%n_sites)
    nf = int(view%n_faces)
    nv = int(view%n_vertices)
    allocate(cells%volumes(ns), cells%surface_areas(ns), cells%site_offsets(ns + 1), &
      cells%face_areas(nf), cells%neighbours(nf), cells%shifts(3, nf), &
      cells%face_offsets(nf + 1), cells%vertex_offsets(3, nv), stat=alloc_status)
    if (alloc_status /= 0) then
      call seams_voronoi_destroy(made)
      call check_status(SEAMS_ERR_NOMEM, raw, stat, errmsg, "could not allocate Voronoi geometry")
      return
    end if
    call c_f_pointer(view%site_offsets, offsets, [ns + 1])
    cells%site_offsets = offsets
    call c_f_pointer(view%face_offsets, offsets, [nf + 1])
    cells%face_offsets = offsets
    if (ns > 0) then
      call c_f_pointer(view%volumes, reals, [ns])
      cells%volumes = reals
      call c_f_pointer(view%surface_areas, reals, [ns])
      cells%surface_areas = reals
    end if
    if (nf > 0) then
      call c_f_pointer(view%face_areas, reals, [nf])
      cells%face_areas = reals
      call c_f_pointer(view%neighbours, integers, [nf])
      cells%neighbours = integers + 1
      call c_f_pointer(view%shifts, shifts, [3, nf])
      cells%shifts = shifts
    end if
    if (nv > 0) then
      call c_f_pointer(view%vertex_offsets, vertices, [3, nv])
      cells%vertex_offsets = vertices
    end if
    call seams_voronoi_destroy(made)
    call check_status(SEAMS_OK, raw, stat, errmsg)
  end subroutine take_cells

  !> Allocate the four columns of a profile and give their addresses. A count below
  !! one leaves them null, and the library then says what is wrong with it.
  subroutine make_profile(bins, profile, columns, cap)
    integer(c_int), intent(in) :: bins
    type(seams_profile), target, intent(out) :: profile
    type(c_ptr), intent(out) :: columns(4)
    integer(c_size_t), intent(out) :: cap
    cap = int(max(bins, 0_c_int), c_size_t)
    allocate(profile%coordinate(cap), profile%number(cap), profile%mass(cap), profile%volume(cap))
    columns(1) = real_address(profile%coordinate, cap)
    columns(2) = real_address(profile%number, cap)
    columns(3) = real_address(profile%mass, cap)
    columns(4) = real_address(profile%volume, cap)
  end subroutine make_profile

  !> The C number of an edge that counts from one, and -1 for the longest edge. Any
  !! number below one becomes -2, which the library refuses.
  pure function axis_of(edge, fallback) result(axis)
    integer(seams_int), intent(in), optional :: edge
    integer(seams_int), intent(in) :: fallback
    integer(c_int) :: axis
    axis = fallback - 1
    if (.not. present(edge)) return
    axis = edge - 1
    if (edge < 1) axis = -2
  end function axis_of

  !> Whether the sizes of an accumulator can become C sizes, which have no sign.
  function counts_ok(n, max_lag, origin_stride, stat, errmsg) result(ok)
    integer(seams_int), intent(in) :: n
    integer(seams_int), intent(in), optional :: max_lag, origin_stride
    integer(seams_int), intent(out), optional :: stat
    character(len=:), allocatable, intent(out), optional :: errmsg
    logical :: ok
    ok = n > 0 .and. opt_int(max_lag, 0_seams_int) >= 0 .and. opt_int(origin_stride, 1_seams_int) > 0
    if (.not. ok) call check_status(SEAMS_ERR_RANGE, c_null_ptr, stat, errmsg, &
      "n and origin_stride are at least one, and max_lag is not negative")
  end function counts_ok

  !> Whether frames and cells have the shapes that the library reads.
  function frames_ok(xyz, boxes, stat, errmsg) result(ok)
    real(seams_real), intent(in) :: xyz(:, :, :), boxes(:, :)
    integer(seams_int), intent(out), optional :: stat
    character(len=:), allocatable, intent(out), optional :: errmsg
    logical :: ok
    ok = size(xyz, 1) == 3 .and. size(xyz) > 0 .and. size(boxes, 1) == 9 .and. size(boxes) > 0
    if (.not. ok) call check_status(SEAMS_ERR_ARG, c_null_ptr, stat, errmsg, &
      "xyz has shape (3, n, frames), and boxes (9, 1) or (9, frames)")
  end function frames_ok

  !> The C argument of a collective variable. A gyration weights every atom alike
  !! unless a ring size is given, and a state counts from zero in C.
  pure function variable_argument(kind, arg) result(choice)
    integer(seams_int), intent(in) :: kind
    integer(seams_int), intent(in), optional :: arg
    integer(c_int) :: choice
    select case (kind)
    case (SEAMS_CV_GYRATION_RG2, SEAMS_CV_GYRATION_VOLUME, SEAMS_CV_GYRATION_E2)
      choice = -1
    case default
      choice = 0
    end select
    if (present(arg)) choice = arg
    if (kind == SEAMS_CV_STATE) choice = choice - 1
  end function variable_argument
end submodule seams_analyses
