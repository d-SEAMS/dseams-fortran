! Copyright (c) d-SEAMS developers
!
!> The analyses against answers that a few lines of Fortran can work out.
program test_analyses
  use seams
  use, intrinsic :: iso_c_binding, only: c_size_t
  use, intrinsic :: iso_fortran_env, only: int64
  use, intrinsic :: ieee_arithmetic, only: ieee_is_nan, ieee_value, ieee_quiet_nan
  implicit none
  integer, parameter :: wp = seams_real
  real(wp), parameter :: pi = acos(-1.0_wp)
  integer :: failures = 0
  integer(int64) :: last = 20270102_int64
  character(len=512) :: root

  root = "."
  if (command_argument_count() > 0) call get_command_argument(1, root)

  call read_the_frame_back
  call move_the_atoms
  call heavy_atoms_and_hydrogens
  call tetrahedral_order_of_a_gas
  call local_structure_index_of_a_gas
  call bond_of_a_dimer
  call radical_cells
  call planar_hexagon
  call quench_to_cubic_ice
  call ring_around_the_cell
  call density_of_a_lattice
  call tube_with_guests
  call centres_and_dipoles
  call one_water_across_the_boundary
  call straight_walk
  call steady_turn
  call unwrapped_paths
  call alignment
  call weight_of_a_bond
  call hexagon_that_opens
  call cages_with_an_edge_window
  call refused_arguments

  if (failures > 0) then
    print "(i0, a)", failures, " checks failed"
    error stop 1
  end if
  print "(a)", "every analysis agrees with its reference"

contains

  subroutine check(ok, what)
    logical, intent(in) :: ok
    character(len=*), intent(in) :: what
    if (ok) return
    failures = failures + 1
    print "(a, a)", "FAILED: ", what
  end subroutine check

  !> Whether two numbers agree to `within`.
  elemental function near(a, b, within) result(yes)
    real(wp), intent(in) :: a, b, within
    logical :: yes
    yes = abs(a - b) <= within
  end function near

  !> The next number of a minimal standard generator, from zero to one.
  function draw() result(u)
    real(wp) :: u
    last = modulo(16807_int64*last, 2147483647_int64)
    u = real(last, wp)/2147483647.0_wp
  end function draw

  !> `n` places in a cube.
  function scattered(n, edge) result(xyz)
    integer, intent(in) :: n
    real(wp), intent(in) :: edge
    real(wp) :: xyz(3, n)
    integer :: i, k
    do i = 1, n
      do k = 1, 3
        xyz(k, i) = edge*draw()
      end do
    end do
  end function scattered

  !> A cube with its corner at zero, in the order of the library.
  pure function cube(edge) result(box)
    real(wp), intent(in) :: edge
    real(wp) :: box(9)
    box = 0.0_wp
    box(4:6) = edge
  end function cube

  !> The nearest image of a difference in a cube.
  pure function shortest(d, edge) result(v)
    real(wp), intent(in) :: d(3), edge
    real(wp) :: v(3)
    v = d - edge*anint(d/edge)
  end function shortest

  !> A frame of atoms of type one in a cube.
  function cubic_frame(xyz, edge, types) result(frame)
    real(wp), contiguous, intent(in) :: xyz(:, :)
    real(wp), intent(in) :: edge
    integer(seams_int), contiguous, intent(in), optional :: types(:)
    type(seams_frame) :: frame
    frame = new_frame()
    call frame%set_frame(xyz, cube(edge), types=types)
  end function cubic_frame

  subroutine read_the_frame_back
    type(seams_frame) :: frame
    real(wp) :: xyz(3, 40), box(9), cell(9)
    real(wp), allocatable :: back(:, :)
    integer(seams_int) :: types(40), ids(40), molecules(40)
    integer(seams_int), allocatable :: seen(:)
    integer :: i
    xyz = scattered(40, 9.0_wp) + 2.0_wp
    box = [1.0_wp, 2.0_wp, 0.5_wp, 12.0_wp, 13.0_wp, 14.0_wp, 1.5_wp, 0.5_wp, 0.25_wp]
    types = [(1 + modulo(i, 3), i = 1, 40)]
    ids = [(100 + 2*i, i = 1, 40)]
    molecules = [((i + 4)/5, i = 1, 40)]
    frame = new_frame()
    call frame%set_frame(xyz, box, types, ids)
    call frame%positions(back)
    call check(all(shape(back) == [3, 40]), "shape of the positions")
    call check(all(back == xyz), "positions come back as they went in")
    call frame%types(seen)
    call check(all(seen == types), "types come back")
    call frame%ids(seen)
    call check(all(seen == ids), "ids come back")
    call frame%set_molecules(molecules)
    call frame%molecules(seen)
    call check(all(seen == molecules), "molecules come back")
    call frame%cell(cell)
    call check(all(near(cell, box, 1e-12_wp)), "the cell comes back")
  end subroutine read_the_frame_back

  subroutine move_the_atoms
    type(seams_frame) :: frame
    real(wp) :: xyz(3, 20), moved(3, 20), broken(3, 20), cell(9)
    real(wp), allocatable :: back(:, :)
    integer(seams_int), allocatable :: types(:)
    integer(seams_int) :: stat
    integer :: pass
    xyz = scattered(20, 10.0_wp)
    frame = cubic_frame(xyz, 10.0_wp, spread(3_seams_int, 1, 20))
    do pass = 1, 2
      call frame%stage_positions(pass == 2)
      moved = scattered(20, 10.0_wp)
      call frame%set_positions(moved)
      call frame%positions(back)
      call check(all(back == moved), "set_positions moves the atoms")
      call frame%types(types)
      call check(all(types == 3), "set_positions keeps the types")
      broken = xyz
      broken(2, 20) = ieee_value(1.0_wp, ieee_quiet_nan)
      call frame%set_positions(broken, stat=stat)
      call check(stat == SEAMS_ERR_ARG, "a coordinate that is not a number is refused")
      call frame%positions(back)
      call check(all(back == moved), "a refused call leaves the frame as it was")
    end do
    call frame%set_positions(moved, cube(11.0_wp))
    call frame%cell(cell)
    call check(all(near(cell(4:6), 11.0_wp, 0.0_wp)), "set_positions changes the cell")
    call frame%set_positions(moved(:, :19), stat=stat)
    call check(stat == SEAMS_ERR_RANGE, "another number of atoms is refused")
  end subroutine move_the_atoms

  subroutine heavy_atoms_and_hydrogens
    type(seams_frame) :: frame
    type(seams_hydrogen_bond), allocatable :: bonds(:)
    real(wp) :: heavy(3, 2), hydrogen(3, 4), none(3, 0)
    real(wp), allocatable :: back(:, :)
    integer(seams_int), allocatable :: seen(:)
    integer(seams_int) :: no_types(0), stat
    heavy = reshape([5.0_wp, 5.0_wp, 5.0_wp, 7.8_wp, 5.0_wp, 5.0_wp], [3, 2])
    hydrogen = reshape([5.96_wp, 5.0_wp, 5.0_wp, 4.7_wp, 5.9_wp, 5.0_wp, &
      8.1_wp, 5.9_wp, 5.0_wp, 8.1_wp, 4.1_wp, 5.0_wp], [3, 4])
    frame = new_frame()
    call frame%set_hydrogen_frame(heavy, [1_seams_int, 1_seams_int], hydrogen, &
      spread(2_seams_int, 1, 4), cube(20.0_wp), heavy_molecules=[7_seams_int, 8_seams_int], &
      hydrogen_molecules=[7_seams_int, 7_seams_int, 8_seams_int, 8_seams_int])
    call check(frame%count() == 6, "heavy atoms and hydrogens make one frame")
    call frame%positions(back)
    call check(all(back(:, 3:) == hydrogen), "the hydrogens follow the heavy atoms")
    call frame%ids(seen)
    call check(all(seen == [1, 2, 3, 4, 5, 6]), "ids count from one")
    call frame%molecules(seen)
    call check(all(seen == [7, 8, 7, 7, 8, 8]), "the molecules are kept")
    call frame%hydrogen_bonds(bonds)
    call check(size(bonds) == 1, "the dimer has one bond")
    call frame%set_hydrogen_frame(heavy, [1_seams_int, 1_seams_int], none, no_types, cube(20.0_wp))
    call check(frame%count() == 2, "a frame may have no hydrogen")
    call frame%set_hydrogen_frame(heavy, [1_seams_int], none, no_types, cube(20.0_wp), stat=stat)
    call check(stat == SEAMS_ERR_ARG, "every heavy atom needs a type")
  end subroutine heavy_atoms_and_hydrogens

  !> Distances from one atom to some others, and the directions, nearest first.
  subroutine shell_of(xyz, edge, centre, partners, distance, direction)
    real(wp), intent(in) :: xyz(:, :), edge
    integer, intent(in) :: centre
    integer(seams_int), intent(in) :: partners(:)
    real(wp), allocatable, intent(out) :: distance(:), direction(:, :)
    real(wp) :: v(3), r
    integer :: i, k, n
    allocate(distance(size(partners)), direction(3, size(partners)))
    n = 0
    do i = 1, size(partners)
      if (partners(i) == centre) cycle
      v = shortest(xyz(:, partners(i)) - xyz(:, centre), edge)
      r = norm2(v)
      k = n
      do while (k > 0)
        if (distance(k) <= r) exit
        distance(k + 1) = distance(k)
        direction(:, k + 1) = direction(:, k)
        k = k - 1
      end do
      distance(k + 1) = r
      direction(:, k + 1) = v/r
      n = n + 1
    end do
    distance = distance(:n)
    direction = direction(:, :n)
  end subroutine shell_of

  !> Errington and Debenedetti over the first `n` directions.
  function order_of(direction, n) result(q)
    real(wp), intent(in) :: direction(:, :)
    integer, intent(in) :: n
    real(wp) :: q
    integer :: j, k
    q = 0.0_wp
    do j = 1, n - 1
      do k = j + 1, n
        q = q + (dot_product(direction(:, j), direction(:, k)) + 1.0_wp/3.0_wp)**2
      end do
    end do
    q = 1.0_wp - 9.0_wp/(2.0_wp*n*(n - 1))*q
  end function order_of

  subroutine tetrahedral_order_of_a_gas
    integer, parameter :: n = 80
    real(wp), parameter :: edge = 12.0_wp, cutoff = 4.5_wp
    type(seams_frame) :: frame
    real(wp) :: xyz(3, n), want
    real(wp), allocatable :: q(:), distance(:), direction(:, :)
    integer(seams_int) :: every(n), centres(3), partners(40)
    integer :: i, within
    logical :: nearest, inside
    xyz = scattered(n, edge)
    frame = cubic_frame(xyz, edge)
    every = [(i, i = 1, n)]
    centres = [5_seams_int, 80_seams_int, 1_seams_int]
    partners = every(2:80:2)
    call frame%tetrahedral_order(q)
    call check(size(q) == n, "every atom is a centre")
    nearest = .true.
    do i = 1, n
      call shell_of(xyz, edge, i, every, distance, direction)
      nearest = nearest .and. near(q(i), order_of(direction, 4), 1e-10_wp)
    end do
    call check(nearest, "tetrahedral order of the four nearest")
    call frame%tetrahedral_order(q, cutoff=cutoff)
    inside = .true.
    do i = 1, n
      call shell_of(xyz, edge, i, every, distance, direction)
      within = count(distance <= cutoff)
      if (within < 4) then
        inside = inside .and. ieee_is_nan(q(i))
      else
        inside = inside .and. near(q(i), order_of(direction, within), 1e-10_wp)
      end if
    end do
    call check(inside, "tetrahedral order within a cutoff")
    call frame%tetrahedral_order(q, centres=centres, partners=partners)
    call check(size(q) == 3, "one value for each centre")
    do i = 1, 3
      call shell_of(xyz, edge, int(centres(i)), partners, distance, direction)
      want = order_of(direction, 4)
      call check(near(q(i), want, 1e-10_wp), "tetrahedral order of a selection")
    end do
    call frame%tetrahedral_order(q, centres=every(:0))
    call check(size(q) == 0, "no centre gives no value")
  end subroutine tetrahedral_order_of_a_gas

  subroutine local_structure_index_of_a_gas
    integer, parameter :: n = 80
    real(wp), parameter :: edge = 12.0_wp
    type(seams_frame) :: frame
    real(wp) :: xyz(3, n), want, mean
    real(wp), allocatable :: index(:), distance(:), direction(:, :), gaps(:)
    integer(seams_int) :: every(n)
    integer :: i, within
    logical :: same
    xyz = scattered(n, edge)
    frame = cubic_frame(xyz, edge)
    every = [(i, i = 1, n)]
    call frame%local_structure_index(index)
    same = .true.
    do i = 1, n
      call shell_of(xyz, edge, i, every, distance, direction)
      within = count(distance <= 3.7_wp)
      if (within == 0) then
        same = same .and. ieee_is_nan(index(i))
        cycle
      end if
      gaps = distance(2:within + 1) - distance(1:within)
      mean = sum(gaps)/within
      want = sum((gaps - mean)**2)/within
      same = same .and. near(index(i), want, 1e-10_wp)
    end do
    call check(same, "local structure index")
  end subroutine local_structure_index_of_a_gas

  subroutine bond_of_a_dimer
    type(seams_frame) :: frame
    type(seams_hydrogen_bond), allocatable :: bonds(:)
    real(wp) :: xyz(3, 6), to_donor(3), to_hydrogen(3), angle
    integer(seams_int) :: n_bonds
    ! The donor sits at the lower face, and the acceptor at the upper one.
    xyz = reshape([0.4_wp, 5.0_wp, 5.0_wp, 19.5_wp, 5.2_wp, 5.0_wp, 0.7_wp, 5.9_wp, 5.0_wp, &
      17.7_wp, 5.0_wp, 5.0_wp, 17.4_wp, 5.9_wp, 5.0_wp, 17.4_wp, 4.1_wp, 5.0_wp], [3, 6])
    frame = cubic_frame(xyz, 20.0_wp, [1_seams_int, 2_seams_int, 2_seams_int, 1_seams_int, 2_seams_int, 2_seams_int])
    call frame%set_molecules([1_seams_int, 1_seams_int, 1_seams_int, 2_seams_int, 2_seams_int, 2_seams_int])
    call frame%hydrogen_bonds(bonds)
    n_bonds = frame%hbonds()
    call check(size(bonds) == n_bonds .and. n_bonds == 1, "one bond, counted alike by both calls")
    if (size(bonds) /= 1) return
    call check(bonds(1)%donor == 1 .and. bonds(1)%acceptor == 4 .and. bonds(1)%hydrogen == 2, "atoms of the bond")
    call check(near(bonds(1)%distance, 2.7_wp, 1e-12_wp), "length of the bond")
    to_donor = shortest(xyz(:, 1) - xyz(:, 4), 20.0_wp)
    to_hydrogen = shortest(xyz(:, 2) - xyz(:, 4), 20.0_wp)
    angle = acos(dot_product(to_donor, to_hydrogen)/(norm2(to_donor)*norm2(to_hydrogen)))*180.0_wp/pi
    call check(near(bonds(1)%angle, angle, 1e-9_wp), "angle of the bond at the acceptor")
  end subroutine bond_of_a_dimer

  subroutine radical_cells
    integer, parameter :: n = 40
    type(seams_frame) :: frame
    type(seams_voronoi_geometry) :: plain, equal, mixed
    real(wp) :: radii(n)
    integer(seams_int) :: stat
    integer :: i
    frame = cubic_frame(scattered(n, 10.0_wp), 10.0_wp)
    call frame%voronoi(plain)
    call frame%voronoi_radical(equal, spread(1.3_wp, 1, n))
    call check(all(near(equal%volumes, plain%volumes, 1e-9_wp)), "equal radii give the plain cells")
    radii = [(0.8_wp + 0.5_wp*modulo(i, 3), i = 1, n)]
    call frame%voronoi_radical(mixed, radii)
    call check(near(sum(mixed%volumes), 1000.0_wp, 1e-8_wp), "radical cells fill the box")
    call check(sum(mixed%volumes, mask=radii > 1.5_wp) > sum(plain%volumes, mask=radii > 1.5_wp), &
      "a larger atom takes a larger cell")
    call check(size(mixed%shifts, 2) == size(mixed%face_areas), "one image for each face")
    call frame%voronoi_radical(mixed, radii(:n - 1), stat=stat)
    call check(stat == SEAMS_ERR_ARG, "every atom needs a radius")
    call check(.not. allocated(mixed%volumes), "a refused call gives no cell")
  end subroutine radical_cells

  !> Six atoms on a hexagon in the plane z = 15, the first one moved outwards.
  function hexagon(pull) result(xyz)
    real(wp), intent(in) :: pull
    real(wp) :: xyz(3, 6), r
    integer :: k
    do k = 0, 5
      r = 2.75_wp
      if (k == 0) r = r + pull
      xyz(:, k + 1) = [15.0_wp + r*cos(k*pi/3.0_wp), 15.0_wp + r*sin(k*pi/3.0_wp), 15.0_wp]
    end do
  end function hexagon

  subroutine planar_hexagon
    type(seams_frame) :: frame
    type(seams_rings) :: rings
    type(seams_neighbours) :: bonds
    real(wp) :: xy, xz, yz
    integer(seams_int), allocatable :: winding(:), cycles(:, :), per_atom(:)
    logical, allocatable :: contractible(:)
    frame = cubic_frame(hexagon(0.0_wp), 30.0_wp)
    call frame%ring_coverage(xy, xz, yz)
    call check(near(xy, 1.5_wp*sqrt(3.0_wp)*2.75_wp**2, 1e-9_wp), "area of the hexagon")
    call check(near(xz, 0.0_wp, 1e-9_wp) .and. near(yz, 0.0_wp, 1e-9_wp), "the hexagon is flat")
    rings = frame%rings()
    call rings%winding(1_seams_int, winding, contractible)
    call check(size(winding) == 1, "one ring")
    call check(all(winding == 0) .and. all(contractible), "the hexagon closes inside the cell")
    bonds = frame%neighbours()
    call bonds%chordless(6_seams_int, cycles, per_atom)
    call check(all(shape(cycles) == [6, 1]), "one cycle of six")
    call check(all(cycles(:, 1) == [1, 2, 3, 4, 5, 6]), "the atoms of the cycle in order")
    call check(all(per_atom == 1), "one cycle through each atom")
    call bonds%chordless(4_seams_int, cycles)
    call check(all(shape(cycles) == [4, 0]), "no cycle of four")
  end subroutine planar_hexagon

  !> A shaken crystal against the crystal itself.
  subroutine quench_to_cubic_ice
    type(seams_frame) :: frame
    type(seams_census) :: before, after
    real(wp), parameter :: sites(3, 8) = reshape([real(wp) :: 0, 0, 0, 2, 2, 0, 2, 0, 2, 0, 2, 2, &
      1, 1, 1, 3, 3, 1, 3, 1, 3, 1, 3, 3], [3, 8])
    real(wp) :: crystal(3, 216), shaken(3, 216), a
    integer(seams_int) :: labels, rings, bonds, stat
    integer(seams_int), allocatable :: fresh(:), tally(:)
    character(len=:), allocatable :: reason
    integer :: cell, corner(3)
    a = 4.0_wp*2.75_wp/sqrt(3.0_wp)
    do cell = 0, 26
      corner = [modulo(cell, 3), modulo(cell/3, 3), cell/9]
      crystal(:, 8*cell + 1:8*cell + 8) = a*(sites/4.0_wp + spread(real(corner, wp), 2, 8))
    end do
    shaken = crystal + scattered(216, 1.2_wp) - 0.6_wp
    frame = cubic_frame(shaken, 3.0_wp*a)
    call frame%quenched_census(crystal, before, after, labels, rings, bonds)
    call check(size(after%labels) == 216 .and. all(after%labels == SEAMS_LABEL_CUBIC), "the quench gives cubic ice")
    call check(after%counts(SEAMS_LABEL_CUBIC + 1) == 216 .and. sum(after%counts) == 216, "every atom is counted")
    call check(lbound(after%rings, 1) == 0 .and. ubound(after%rings, 1) == 6, "the index of a ring count is its size")
    call check(after%rings(6) == 432 .and. sum(after%rings) == 432, "two rings of six for each atom")
    call check(labels == count(before%labels /= after%labels) .and. labels > 0, "the labels that changed")
    call check(rings == sum(abs(before%rings - after%rings)), "the rings that changed")
    call check(before%hydrogen_bonds == 0 .and. after%hydrogen_bonds == 0 .and. bonds == 0, "no hydrogen, no bond")
    call frame%chill_plus(fresh, tally)
    call check(all(fresh == before%labels) .and. all(tally == before%counts), "the frame keeps its own labels")
    call frame%quenched_census(1.05_wp*crystal, before, after, box=cube(3.15_wp*a), max_depth=7_seams_int)
    call check(after%rings(6) == 432 .and. ubound(after%rings, 1) == 7, "the crystal scaled up in its own cell")
    call frame%quenched_census(crystal(:, :3), before, after, stat=stat, errmsg=reason)
    call check(stat == SEAMS_ERR_ARG .and. index(reason, "each atom") > 0, "a quench keeps the atoms")
    call frame%quenched_census(crystal, before, after, max_depth=2_seams_int, stat=stat)
    call check(stat == SEAMS_ERR_RANGE .and. .not. allocated(after%rings), "a ring has three members")
  end subroutine quench_to_cubic_ice

  subroutine ring_around_the_cell
    type(seams_frame) :: frame
    type(seams_rings) :: rings
    real(wp) :: xyz(3, 5)
    integer(seams_int), allocatable :: winding(:)
    logical, allocatable :: contractible(:)
    integer(seams_int) :: stat
    integer :: i
    xyz = reshape([(3.0_wp*(i - 1) + 0.5_wp, 15.0_wp, 15.0_wp, i = 1, 5)], [3, 5])
    frame = new_frame()
    call frame%set_ortho(xyz, 15.0_wp, 30.0_wp, 30.0_wp)
    rings = frame%rings(max_depth=5_seams_int)
    call rings%winding(1_seams_int, winding, contractible)
    call check(size(winding) == 1, "one ring around the cell")
    call check(all(abs(winding) == 1) .and. .not. any(contractible), "the ring crosses the cell once")
    call rings%winding(2_seams_int, winding)
    call check(all(winding == 0), "the ring does not cross the other edge")
    call rings%winding(0_seams_int, winding, stat=stat)
    call check(stat == SEAMS_ERR_RANGE, "edges count from one")
  end subroutine ring_around_the_cell

  subroutine density_of_a_lattice
    type(seams_frame) :: frame
    type(seams_profile) :: along_x, along_z, heavy
    real(wp) :: xyz(3, 64), masses(64)
    integer(seams_int) :: types(64), stat
    integer :: i, j, k, n
    n = 0
    do i = 0, 3
      do j = 0, 3
        do k = 0, 3
          n = n + 1
          xyz(:, n) = 2.0_wp*[i, j, k] + 1.0_wp
          types(n) = 1 + merge(1, 0, i < 2)
        end do
      end do
    end do
    frame = cubic_frame(xyz, 8.0_wp, types)
    call frame%density_profile(along_x, bins=4_seams_int, edge=1_seams_int)
    call check(size(along_x%number) == 4, "four bins")
    call check(all(near(along_x%number, 0.125_wp, 1e-12_wp)), "a lattice has one density")
    call check(all(near(along_x%volume, 128.0_wp, 1e-9_wp)), "every bin has its volume")
    call check(all(near(along_x%coordinate, [0.125_wp, 0.375_wp, 0.625_wp, 0.875_wp], 1e-12_wp)), &
      "the coordinate is the middle of a bin")
    masses = 2.0_wp
    call frame%density_profile(heavy, bins=4_seams_int, direction=[0.0_wp, 0.0_wp, 3.0_wp], masses=masses)
    call frame%density_profile(along_z, bins=4_seams_int)
    call check(all(near(heavy%number, along_z%number, 1e-12_wp)), "a direction along an edge is that edge")
    call check(all(near(heavy%mass, 2.0_wp*along_z%number, 1e-12_wp)), "masses weight the density")
    call frame%density_profile(along_x, bins=4_seams_int, edge=1_seams_int, typ=2_seams_int)
    call check(all(near(along_x%number, [0.125_wp, 0.125_wp, 0.0_wp, 0.0_wp], 1e-12_wp)), "a type on its own")
    call frame%density_profile(along_x, bins=0_seams_int, stat=stat)
    call check(stat == SEAMS_ERR_RANGE .and. .not. allocated(along_x%number), "a profile needs a bin")
  end subroutine density_of_a_lattice

  subroutine tube_with_guests
    type(seams_frame) :: frame
    type(seams_pore) :: pore, longest
    type(seams_pore_profiles) :: guests, wall
    type(seams_host_guest) :: found
    real(wp) :: xyz(3, 130), box(9)
    integer(seams_int) :: types(130), stat
    integer :: layer, k, n
    ! Guests on the axis of a tube with ten rings of twelve atoms, 6 angstrom from it.
    n = 0
    do layer = 0, 9
      n = n + 1
      xyz(:, n) = [10.0_wp, 10.0_wp, 2.0_wp*layer + 0.5_wp]
      types(n) = 1
    end do
    do layer = 0, 9
      do k = 0, 11
        n = n + 1
        xyz(:, n) = [10.0_wp + 6.0_wp*cos(k*pi/6.0_wp), 10.0_wp + 6.0_wp*sin(k*pi/6.0_wp), 2.0_wp*layer + 0.5_wp]
        types(n) = 2
      end do
    end do
    frame = cubic_frame(xyz, 20.0_wp, types)
    call frame%pore(pore, edge=3_seams_int, framework_type=2_seams_int)
    call check(pore%edge == 3, "the pore follows the edge")
    call check(all(near(pore%axis, [0.0_wp, 0.0_wp, 1.0_wp], 1e-12_wp)), "axis of the tube")
    call check(all(near(pore%centre(:2), 10.0_wp, 1e-9_wp)), "centre of the tube")
    call check(all(near(pore%fractional_centre(:2), 0.5_wp, 1e-9_wp)), "centre in fractions of the cell")
    call frame%pore(longest, direction=[2.0_wp, 0.0_wp, 0.0_wp], centre=[0.5_wp, 0.25_wp, 0.75_wp])
    call check(longest%edge == 1 .and. all(near(longest%centre(2:), [5.0_wp, 15.0_wp], 1e-9_wp)), &
      "a pore along a direction through a place")
    call frame%pore_profiles(guests, bins=[4_seams_int, 1_seams_int, 5_seams_int], r_max=10.0_wp, &
      typ=1_seams_int, edge=3_seams_int, framework_type=2_seams_int)
    call frame%pore_profiles(wall, bins=[4_seams_int, 1_seams_int, 5_seams_int], r_max=10.0_wp, &
      typ=2_seams_int, edge=3_seams_int, framework_type=2_seams_int)
    call check(all(near(guests%radial%number*guests%radial%volume, [10.0_wp, 0.0_wp, 0.0_wp, 0.0_wp], 1e-9_wp)), &
      "the guests are in the first shell")
    call check(all(near(wall%radial%number*wall%radial%volume, [0.0_wp, 0.0_wp, 120.0_wp, 0.0_wp], 1e-9_wp)), &
      "the wall is in the third shell")
    call check(all(near(guests%axial%number*guests%axial%volume, 2.0_wp, 1e-9_wp)), "two guests in each slice")
    call check(size(guests%azimuthal%coordinate) == 1, "one bin about the axis")
    call frame%host_guest(found, 1_seams_int, framework_type=2_seams_int, cutoff=6.5_wp)
    call check(size(found%guests) == 10 .and. all(found%guests == [(n, n = 1, 10)]), "ten guests")
    call check(all(near(found%distance, 6.0_wp, 1e-9_wp)), "distance to the wall")
    call check(all(found%nearest > 10), "the nearest atom is in the wall")
    call check(all(shape(found%contacts) == [1, 10]), "contacts by species and guest")
    call check(all(found%contacts == 36), "each guest touches three rings of the wall")
    call check(all(found%types == 2), "the species of the wall")
    call frame%host_guest(found, 1_seams_int, framework_type=7_seams_int)
    call check(all(found%nearest == 0) .and. all(found%distance < 0.0_wp), "a frame without that wall")
    call frame%pore(pore, edge=0_seams_int, stat=stat)
    call check(stat == SEAMS_ERR_RANGE, "the edges of a pore count from one")
    box = cube(20.0_wp)
    box(5) = 24.0_wp
    call frame%set_positions(xyz, box)
    call frame%pore(longest)
    call check(longest%edge == 2, "without an edge the pore follows the longest")
  end subroutine tube_with_guests

  subroutine centres_and_dipoles
    integer, parameter :: n_mol = 12
    real(wp), parameter :: edge = 15.0_wp, charge(3) = [-0.8_wp, 0.3_wp, 0.5_wp], mass(3) = [16.0_wp, 1.0_wp, 2.0_wp]
    type(seams_frame) :: frame
    real(wp) :: middle(3, n_mol), part(3, 3), xyz(3, 3*n_mol), charges(3*n_mol), masses(3*n_mol)
    real(wp) :: want(3, n_mol), dipole(3, n_mol), arrow(3, n_mol), heavy(3)
    integer(seams_int) :: ids(3*n_mol)
    integer(seams_int), allocatable :: molecules(:)
    real(wp), allocatable :: centres(:, :), dipoles(:, :), directions(:, :)
    integer :: m, a, n
    logical :: same
    middle = scattered(n_mol, edge)
    n = 0
    do m = 1, n_mol
      part = scattered(3, 1.6_wp) - 0.8_wp
      heavy = matmul(part, mass)/sum(mass)
      want(:, m) = middle(:, m) + heavy
      dipole(:, m) = matmul(part, charge)
      arrow(:, m) = 0.5_wp*(part(:, 2) + part(:, 3)) - part(:, 1)
      do a = 1, 3
        n = n + 1
        xyz(:, n) = modulo(middle(:, m) + part(:, a), edge)
        ids(n) = 50 - m
        charges(n) = charge(a)
        masses(n) = mass(a)
      end do
    end do
    frame = cubic_frame(xyz, edge)
    call frame%set_molecules(ids)
    call frame%molecule_centres(molecules, centres, masses=masses)
    call check(size(molecules) == n_mol, "twelve molecules")
    same = .true.
    do m = 1, size(molecules)
      same = same .and. norm2(shortest(centres(:, m) - want(:, 50 - molecules(m)), edge)) < 1e-9_wp
    end do
    call check(same, "centres of mass across the boundary")
    call frame%molecule_dipoles(molecules, dipoles, directions, charges=charges)
    same = .true.
    do m = 1, size(molecules)
      same = same .and. norm2(dipoles(:, m) - dipole(:, 50 - molecules(m))) < 1e-9_wp
      same = same .and. norm2(directions(:, m) - dipoles(:, m)/norm2(dipoles(:, m))) < 1e-12_wp
    end do
    call check(same, "dipoles across the boundary")
    call frame%molecule_dipoles(molecules, dipoles, directions)
    same = .true.
    do m = 1, size(molecules)
      same = same .and. norm2(dipoles(:, m) - arrow(:, 50 - molecules(m))) < 1e-9_wp
    end do
    call check(same, "without charges the vector goes from the first atom to the others")
    call frame%molecule_centres(molecules, centres, ids=spread(1_seams_int, 1, 3*n_mol))
    call check(size(molecules) == 1, "ids in the call replace the stored ones")
  end subroutine centres_and_dipoles

  subroutine one_water_across_the_boundary
    type(seams_frame) :: frame
    type(seams_water_vectors) :: water
    real(wp) :: first(3), second(3), xyz(3, 3)
    first = [-0.6_wp, 0.7_wp, 0.1_wp]
    second = [0.5_wp, 0.8_wp, -0.2_wp]
    xyz(:, 1) = [0.2_wp, 9.8_wp, 5.0_wp]
    xyz(:, 2) = modulo(xyz(:, 1) + first, 10.0_wp)
    xyz(:, 3) = modulo(xyz(:, 1) + second, 10.0_wp)
    frame = cubic_frame(xyz, 10.0_wp, [1_seams_int, 2_seams_int, 2_seams_int])
    call frame%set_molecules([4_seams_int, 4_seams_int, 4_seams_int])
    call frame%water_vectors(water)
    call check(size(water%molecules) == 1 .and. all(water%molecules == 4), "one water")
    call check(all(near(water%oh_mid(:, 1), 0.5_wp*(first + second), 1e-12_wp)), "middle of the hydrogens")
    call check(all(near(water%hh(:, 1), second - first, 1e-12_wp)), "line of the hydrogens")
    call check(near(norm2(water%bisector), 1.0_wp, 1e-12_wp) .and. near(norm2(water%hh_unit), 1.0_wp, 1e-12_wp), &
      "the directions have length one")
  end subroutine one_water_across_the_boundary

  subroutine straight_walk
    integer, parameter :: n = 6, frames = 21
    real(wp), parameter :: edge = 9.0_wp, dt = 0.5_wp
    type(seams_displacement) :: walk, shared
    real(wp) :: start(3, n), step(3, n), total, axial, lateral, exponent, t
    real(wp), allocatable :: time(:), all_ways(:), along(:), across(:)
    integer(c_size_t), allocatable :: origins(:)
    integer(seams_int) :: stat
    integer :: k
    logical :: same
    start = scattered(n, edge)
    step = scattered(n, 2.0_wp) - 1.0_wp
    walk = new_displacement(int(n, seams_int), dt=dt)
    shared = walk
    do k = 0, frames - 1
      call shared%push(modulo(start + k*step, edge), cube(edge))
    end do
    call walk%curve(time, all_ways, along, across, origins)
    call check(size(time) == frames, "every lag is kept")
    same = .true.
    do k = 1, size(time)
      t = (k - 1)*dt
      same = same .and. near(time(k), t, 1e-12_wp)
      same = same .and. near(all_ways(k), sum(step**2)/n*(k - 1)**2, 1e-8_wp)
      same = same .and. near(along(k), sum(step(3, :)**2)/n*(k - 1)**2, 1e-8_wp)
      same = same .and. near(across(k), sum(step(:2, :)**2)/n*(k - 1)**2, 1e-8_wp)
      same = same .and. origins(k) == frames - k + 1
    end do
    call check(same, "a straight walk grows with the square of time")
    call walk%fit(total, axial, lateral, exponent)
    call check(near(exponent, 2.0_wp, 1e-6_wp), "a straight walk has an exponent of two")
    call walk%push(start(:, :n - 1), stat=stat)
    call check(stat == SEAMS_ERR_RANGE, "every frame has the same atoms")
    call walk%close()
    call shared%fit(total)
    call check(total > 0.0_wp, "a copy outlives the first owner")
    call walk%curve(time, all_ways, along, across, stat=stat)
    call check(stat == SEAMS_ERR_NULL, "a closed accumulator says so")
  end subroutine straight_walk

  subroutine steady_turn
    type(seams_reorientation) :: turn
    real(wp) :: vectors(3, 2), c1_integral, c1_exponential, c2_integral, c2_exponential, angle, quarter
    real(wp), allocatable :: time(:), c1(:), c2(:)
    integer :: k
    logical :: same
    turn = new_reorientation(2_seams_int, max_lag=20_seams_int)
    do k = 0, 59
      angle = k*pi/20.0_wp
      vectors(:, 1) = 3.0_wp*[cos(angle), sin(angle), 0.0_wp]
      vectors(:, 2) = [0.0_wp, sin(angle), cos(angle)]
      call turn%push(vectors)
    end do
    call turn%curve(time, c1, c2)
    call check(size(c1) == 21, "the lags end at the largest one")
    same = .true.
    do k = 1, size(c1)
      angle = (k - 1)*pi/20.0_wp
      same = same .and. near(c1(k), cos(angle), 1e-10_wp)
      same = same .and. near(c2(k), 1.5_wp*cos(angle)**2 - 0.5_wp, 1e-10_wp)
    end do
    call check(same, "a steady turn is a cosine")
    call turn%fit(c1_integral, c1_exponential, c2_integral, c2_exponential)
    quarter = sum(c1(2:10)) + 0.5_wp*(c1(1) + c1(11))
    call check(near(c1_integral, quarter, 1e-9_wp), "the integral ends where the curve first reaches zero")
  end subroutine steady_turn

  subroutine unwrapped_paths
    integer, parameter :: n = 4, frames = 12
    real(wp), parameter :: edge = 8.0_wp
    real(wp) :: start(3, n), step(3, 2), xyz(3, n, frames), want(3, n, frames), box(9, 1), boxes(9, frames)
    real(wp), allocatable :: unwrapped(:, :, :), centres(:, :, :)
    integer(seams_int), allocatable :: molecules(:)
    integer(seams_int) :: stat
    integer :: k, i
    logical :: same
    start(:, 1) = [1.0_wp, 7.5_wp, 4.0_wp]
    start(:, 2) = start(:, 1) + [0.9_wp, 0.4_wp, 0.0_wp]
    start(:, 3) = [6.0_wp, 2.0_wp, 0.2_wp]
    start(:, 4) = start(:, 3) + [0.0_wp, 0.3_wp, -0.9_wp]
    step = reshape([1.3_wp, 0.9_wp, -1.1_wp, -0.7_wp, 1.2_wp, 0.6_wp], [3, 2])
    do k = 1, frames
      do i = 1, n
        want(:, i, k) = start(:, i) + (k - 1)*step(:, (i + 1)/2)
      end do
    end do
    xyz = modulo(want, edge)
    box(:, 1) = cube(edge)
    boxes = spread(cube(edge), 2, frames)
    call unwrap_positions(xyz, box, unwrapped)
    same = .true.
    do k = 1, frames
      same = same .and. all(near(unwrapped(:, :, k) - unwrapped(:, :, 1), want(:, :, k) - want(:, :, 1), 1e-9_wp))
    end do
    call check(same, "paths across the boundary")
    call unwrap_positions(xyz, boxes, unwrapped)
    call check(all(near(unwrapped(:, :, frames) - unwrapped(:, :, 1), want(:, :, frames) - want(:, :, 1), 1e-9_wp)), &
      "one cell for every frame")
    call unwrap_centres(xyz, box, [3_seams_int, 3_seams_int, 9_seams_int, 9_seams_int], molecules, centres)
    call check(all(molecules == [3, 9]), "two molecules")
    call check(all(shape(centres) == [3, 2, frames]), "shape of the centres")
    same = .true.
    do k = 1, frames
      same = same .and. all(near(centres(:, :, k) - centres(:, :, 1), (k - 1)*step, 1e-9_wp))
    end do
    call check(same, "paths of the centres")
    call check(norm2(shortest(centres(:, 1, 1) - 0.5_wp*(start(:, 1) + start(:, 2)), edge)) < 1e-9_wp, &
      "the first centre is in the middle of its atoms")
    call unwrap_positions(xyz, boxes(:, :5), unwrapped, stat=stat)
    call check(stat /= SEAMS_OK .and. .not. allocated(unwrapped), "one cell, or one for each frame")
  end subroutine unwrapped_paths

  subroutine alignment
    real(wp) :: vectors(3, 30), axis(3), cosine, first, second
    real(wp), allocatable :: cos_theta(:), p2(:)
    integer :: i
    logical :: same
    vectors = scattered(30, 2.0_wp) - 1.0_wp
    axis = [1.0_wp, -2.0_wp, 0.5_wp]
    call orientation_order(vectors, axis, cos_theta, p2, first, second)
    same = .true.
    do i = 1, 30
      cosine = dot_product(vectors(:, i), axis)/(norm2(vectors(:, i))*norm2(axis))
      same = same .and. near(cos_theta(i), cosine, 1e-12_wp) .and. near(p2(i), 1.5_wp*cosine**2 - 0.5_wp, 1e-12_wp)
    end do
    call check(same, "cosines against an axis")
    call check(near(first, sum(cos_theta)/30, 1e-12_wp) .and. near(second, sum(p2)/30, 1e-12_wp), "their means")
  end subroutine alignment

  subroutine weight_of_a_bond
    type(seams_switch) :: bond
    real(wp) :: r, weight, slope, before, after, u, want
    integer :: i
    logical :: value_ok, slope_ok
    value_ok = .true.
    slope_ok = .true.
    do i = 0, 20
      r = 2.8_wp + 0.063_wp*i
      call bond%value(r, weight, slope)
      call bond%value(r - 1e-5_wp, before)
      call bond%value(r + 1e-5_wp, after)
      want = 1.0_wp
      if (r > 3.0_wp) want = 1.0_wp/(1.0_wp + ((r - 3.0_wp)/0.5_wp)**6)
      u = min(max((r - 3.5_wp)/0.5_wp, 0.0_wp), 1.0_wp)
      want = want*(1.0_wp - u**3*(10.0_wp - 15.0_wp*u + 6.0_wp*u**2))
      value_ok = value_ok .and. near(weight, want, 1e-12_wp)
      slope_ok = slope_ok .and. near(slope, (after - before)/2e-5_wp, 1e-6_wp)
    end do
    call check(value_ok, "weight of a bond")
    call check(slope_ok, "slope of the weight")
  end subroutine weight_of_a_bond

  subroutine hexagon_that_opens
    type(seams_frame) :: frame
    type(seams_collective) :: variables
    real(wp) :: xyz(3, 6), value, size2, up, down, want
    real(wp), allocatable :: gradient(:, :), chi(:), pull(:, :, :)
    integer(seams_int) :: bonds, rings, ringed, compact, both, stat
    integer :: i, k
    logical :: same
    xyz = hexagon(0.9_wp)
    frame = cubic_frame(xyz, 30.0_wp)
    variables = new_collective()
    call check(variables%needs_rebuild(frame), "a new workspace has no list")
    call variables%rebuild(frame)
    call check(.not. variables%needs_rebuild(frame), "a rebuild makes the lists")
    call variables%topology(bonds, rings)
    call check(bonds == 6 .and. rings == 1, "six bonds and one ring")
    call variables%value(frame, SEAMS_CV_RING_COUNT, value, arg=6_seams_int, gradient=gradient)
    call check(value > 0.0_wp .and. value < 1.0_wp, "a stretched ring counts in part")
    same = .true.
    do i = 1, 6
      do k = 1, 3
        up = ring_count_at(variables, frame, xyz, i, k, 1e-5_wp)
        down = ring_count_at(variables, frame, xyz, i, k, -1e-5_wp)
        same = same .and. near(gradient(k, i), (up - down)/2e-5_wp, 1e-6_wp)
      end do
    end do
    call check(same, "gradient of the number of rings")
    call frame%set_positions(xyz)
    call variables%value(frame, SEAMS_CV_GYRATION_RG2, size2)
    want = 0.0_wp
    do i = 1, 6
      want = want + sum((xyz(:, i) - sum(xyz, 2)/6)**2)/6
    end do
    call check(near(size2, want, 1e-10_wp), "squared radius of gyration")

    ringed = 0
    call variables%add_clause(ringed, SEAMS_CV_RING_COUNT, 0.5_wp, 0.1_wp, arg=6_seams_int)
    compact = 0
    call variables%add_clause(compact, SEAMS_CV_GYRATION_RG2, 9.0_wp, 1.0_wp, above=.false.)
    both = 0
    call variables%add_clause(both, SEAMS_CV_STATE, 0.0_wp, 0.0_wp, arg=ringed)
    call variables%add_clause(both, SEAMS_CV_STATE, 0.0_wp, 0.0_wp, arg=compact)
    call check(ringed == 1 .and. compact == 2 .and. both == 3, "states count from one")
    call variables%states(frame, chi, pull)
    call check(size(chi) == 3 .and. all(shape(pull) == [3, 6, 3]), "three states with their gradients")
    call check(near(chi(1), 1.0_wp/(1.0_wp + exp(-(value - 0.5_wp)/0.1_wp)), 1e-10_wp), "a state that rises")
    call check(near(chi(2), 1.0_wp/(1.0_wp + exp((size2 - 9.0_wp)/1.0_wp)), 1e-10_wp), "a state that falls")
    call check(near(chi(3), chi(1)*chi(2), 1e-10_wp), "a state of two others")
    call check(all(near(pull(:, :, 1), gradient*chi(1)*(1.0_wp - chi(1))/0.1_wp, 1e-8_wp)), "gradient of a state")
    call variables%value(frame, SEAMS_CV_STATE, value, arg=both)
    call check(near(value, chi(3), 1e-12_wp), "a state is a variable too")

    ringed = 5
    call variables%add_clause(ringed, SEAMS_CV_RING_COUNT, 0.5_wp, 0.1_wp, stat=stat)
    call check(stat == SEAMS_ERR_RANGE, "a state that is not open is refused")
    xyz(1, 2) = xyz(1, 2) - 1.0_wp
    call frame%set_positions(xyz)
    call check(variables%needs_rebuild(frame), "a far move needs new lists")
    call variables%value(frame, SEAMS_CV_RING_COUNT, value, stat=stat)
    call check(stat == SEAMS_ERR_STATE, "old lists are refused")
  end subroutine hexagon_that_opens

  !> The number of hexagons after one coordinate of `xyz` has moved by `shift`.
  function ring_count_at(variables, frame, xyz, atom, axis, shift) result(number)
    type(seams_collective), intent(inout) :: variables
    type(seams_frame), intent(inout) :: frame
    real(wp), intent(in) :: xyz(:, :), shift
    integer, intent(in) :: atom, axis
    real(wp) :: number, moved(3, size(xyz, 2))
    moved = xyz
    moved(axis, atom) = moved(axis, atom) + shift
    call frame%set_positions(moved)
    call variables%value(frame, SEAMS_CV_RING_COUNT, number, arg=6_seams_int)
  end function ring_count_at

  subroutine cages_with_an_edge_window
    type(seams_frame) :: frame
    integer(seams_int) :: cages, atoms, same_cages, same_atoms, none, no_atom
    frame = new_frame()
    call frame%read(trim(root)//"/input/traj/genice_sI.lammpstrj", type_filter=1_seams_int)
    call frame%signature("512", cages, atoms)
    call frame%signature("512", same_cages, same_atoms, edges=[2.65_wp, 3.15_wp])
    call check(cages == 2 .and. same_cages == 2 .and. atoms == same_atoms, "the default window of an edge")
    call frame%signature("512", none, no_atom, edges=[0.1_wp, 0.2_wp])
    call check(none == 0 .and. no_atom == 0, "no cage has such short edges")
  end subroutine cages_with_an_edge_window

  subroutine refused_arguments
    type(seams_frame) :: frame, empty
    type(seams_collective) :: variables
    type(seams_displacement) :: walk
    real(wp), allocatable :: q(:), xyz(:, :)
    integer(seams_int) :: stat, nobody(0)
    character(len=:), allocatable :: reason
    empty = new_frame()
    call empty%positions(xyz, stat, reason)
    call check(stat == SEAMS_ERR_STATE .and. index(reason, "no atoms") > 0, "a frame without atoms says so")
    frame = cubic_frame(scattered(30, 10.0_wp), 10.0_wp)
    call frame%tetrahedral_order(q, partners=nobody, stat=stat, errmsg=reason)
    call check(stat == SEAMS_ERR_ARG .and. index(reason, "partners") > 0, "no partner is not every partner")
    call frame%tetrahedral_order(q, centres=[31_seams_int], stat=stat, errmsg=reason)
    call check(stat == SEAMS_ERR_ARG .and. index(reason, "outside the frame") > 0, "a centre outside the frame")
    call frame%local_structure_index(q, cutoff=-1.0_wp, stat=stat)
    call check(stat == SEAMS_ERR_RANGE .and. .not. allocated(q), "a negative cutoff")
    variables = new_collective(max_ring=2_seams_int, stat=stat)
    call check(stat == SEAMS_ERR_RANGE, "a ring has three members")
    variables = new_collective()
    call variables%rebuild(frame, atoms=nobody, stat=stat, errmsg=reason)
    call check(stat == SEAMS_ERR_ARG .and. index(reason, "atoms") > 0, "no atom is not every atom")
    walk = new_displacement(0_seams_int, stat=stat)
    call check(stat == SEAMS_ERR_RANGE, "a walk needs a particle")
    walk = new_displacement(3_seams_int, max_lag=-1_seams_int, stat=stat)
    call check(stat == SEAMS_ERR_RANGE, "a lag is not negative")
    call frame%close()
    call frame%tetrahedral_order(q, stat=stat, errmsg=reason)
    call check(stat == SEAMS_ERR_NULL .and. index(reason, "closed") > 0, "a closed frame says so")
  end subroutine refused_arguments
end program test_analyses
