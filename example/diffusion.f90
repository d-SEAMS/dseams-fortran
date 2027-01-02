! Copyright (c) d-SEAMS developers
!> The coefficient of a random walk, and the correlation of a steady turn.
program diffusion_demo
  use seams
  implicit none
  integer, parameter :: wp = seams_real, n = 500, frames = 400
  real(wp), parameter :: edge = 20.0_wp
  type(seams_displacement) :: walk
  type(seams_reorientation) :: turn
  real(wp) :: xyz(3, n), step(3, n), box(9), direction(3, 1), angle, coefficient, exponent
  real(wp), allocatable :: time(:), c1(:), c2(:)
  integer :: frame, i, seed_size

  call random_seed(size=seed_size)
  call random_seed(put=[(20270102 + i, i = 1, seed_size)])
  box = [0.0_wp, 0.0_wp, 0.0_wp, edge, edge, edge, 0.0_wp, 0.0_wp, 0.0_wp]
  call random_number(xyz)
  xyz = edge*xyz

  ! A step is even from -0.5 to 0.5 angstrom along x, y and z. Its variance is 1/12 in
  ! each, so the coefficient is 1/24 square angstrom for each frame.
  walk = new_displacement(int(n, seams_int), max_lag=50_seams_int)
  do frame = 1, frames
    call walk%push(xyz, box)
    call random_number(step)
    xyz = modulo(xyz + step - 0.5_wp, edge)
  end do
  call walk%fit(coefficient, exponent=exponent, t_start=5.0_wp, t_end=50.0_wp)
  print "(a, f5.2)", "diffusion coefficient", coefficient
  print "(a, f4.1)", "exponent of time", exponent
  if (abs(coefficient*24.0_wp - 1.0_wp) > 0.1_wp) error stop "the coefficient is 1/24"

  ! A direction that turns by nine degrees in every frame.
  turn = new_reorientation(1_seams_int, max_lag=20_seams_int)
  do frame = 0, 59
    angle = frame*acos(-1.0_wp)/20.0_wp
    direction(:, 1) = [cos(angle), sin(angle), 0.0_wp]
    call turn%push(direction)
  end do
  call turn%curve(time, c1, c2)
  print "(a)", "lag    c1    c2"
  do i = 1, 21, 10
    print "(i3, 2f6.2)", nint(time(i)), c1(i), c2(i)
  end do
  if (abs(c1(21) + 1.0_wp) > 1e-9_wp) error stop "twenty frames make half a turn"
end program diffusion_demo
