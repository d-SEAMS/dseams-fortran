! Copyright (c) d-SEAMS developers
!> The axis of a tube, the shells around it, and what each guest touches.
program pore_demo
  use seams
  implicit none
  integer, parameter :: wp = seams_real
  type(seams_frame) :: frame
  type(seams_pore) :: pore
  type(seams_pore_profiles) :: guests, wall
  type(seams_host_guest) :: found
  real(wp) :: xyz(3, 130), box(9), angle
  integer(seams_int) :: types(130), bins(3)
  integer :: layer, k, n

  ! Ten rings of twelve wall atoms, 6 angstrom from the axis, and ten guests on it.
  n = 0
  do layer = 0, 9
    n = n + 1
    xyz(:, n) = [10.0_wp, 10.0_wp, 2.0_wp*layer]
    types(n) = 1
    do k = 0, 11
      n = n + 1
      angle = k*acos(-1.0_wp)/6.0_wp
      xyz(:, n) = [10.0_wp + 6.0_wp*cos(angle), 10.0_wp + 6.0_wp*sin(angle), 2.0_wp*layer]
      types(n) = 2
    end do
  end do
  box = [0.0_wp, 0.0_wp, 0.0_wp, 20.0_wp, 20.0_wp, 20.0_wp, 0.0_wp, 0.0_wp, 0.0_wp]
  frame = new_frame()
  call frame%set_frame(xyz, box, types)

  call frame%pore(pore, edge=3_seams_int, framework_type=2_seams_int)
  print "(a, 2f6.1)", "centre", pore%centre(1:2)

  bins = [4_seams_int, 1_seams_int, 1_seams_int]
  call frame%pore_profiles(guests, bins, r_max=10.0_wp, typ=1_seams_int, edge=3_seams_int, &
    framework_type=2_seams_int)
  call frame%pore_profiles(wall, bins, r_max=10.0_wp, typ=2_seams_int, edge=3_seams_int, &
    framework_type=2_seams_int)
  print "(a, 4i4)", "guests in each shell", nint(guests%radial%number*guests%radial%volume)
  print "(a, 4i4)", "wall in each shell  ", nint(wall%radial%number*wall%radial%volume)

  call frame%host_guest(found, guest_type=1_seams_int, framework_type=2_seams_int, cutoff=6.5_wp)
  print "(a, f4.1)", "distance to the wall", found%distance(1)
  print "(a, i0)", "contacts of a guest ", found%contacts(1, 1)
  if (any(found%contacts /= 36)) error stop "each guest touches three rings of twelve"
end program pore_demo
