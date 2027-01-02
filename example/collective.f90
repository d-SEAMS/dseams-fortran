! Copyright (c) d-SEAMS developers
!> The number of hexagons as one molecule leaves its ring.
program collective_demo
  use seams
  implicit none
  integer, parameter :: wp = seams_real
  real(wp), parameter :: pulls(5) = [0.0_wp, 0.75_wp, 1.0_wp, 1.25_wp, 1.5_wp]
  type(seams_frame) :: frame
  type(seams_collective) :: variables
  real(wp) :: box(9), number
  real(wp), allocatable :: gradient(:, :)
  integer :: i

  box = [0.0_wp, 0.0_wp, 0.0_wp, 30.0_wp, 30.0_wp, 30.0_wp, 0.0_wp, 0.0_wp, 0.0_wp]
  frame = new_frame()
  call frame%set_frame(hexagon(0.0_wp), box)
  variables = new_collective()
  print "(a)", "pull  count   slope"
  do i = 1, size(pulls)
    call frame%set_positions(hexagon(pulls(i)))
    if (variables%needs_rebuild(frame)) call variables%rebuild(frame)
    call variables%value(frame, SEAMS_CV_RING_COUNT, number, arg=6_seams_int, gradient=gradient)
    print "(f4.2, f7.3, f8.3)", pulls(i), number, gradient(1, 1)
  end do
  if (number > 0.01_wp) error stop "the ring is open at the end"

contains

  !> Six atoms with edges of 2.75 angstrom, the first one pulled outwards.
  function hexagon(pull) result(xyz)
    real(wp), intent(in) :: pull
    real(wp) :: xyz(3, 6), angle, radius
    integer :: k
    do k = 1, 6
      angle = (k - 1)*acos(-1.0_wp)/3.0_wp
      radius = 2.75_wp
      if (k == 1) radius = radius + pull
      xyz(:, k) = [15.0_wp + radius*cos(angle), 15.0_wp + radius*sin(angle), 15.0_wp]
    end do
  end function hexagon
end program collective_demo
