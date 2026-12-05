! Copyright (c) d-SEAMS developers
program hbond_lifetime_demo
  use seams
  use, intrinsic :: iso_c_binding, only: c_size_t
  implicit none
  type(seams_frame) :: frame
  type(seams_hbond_lifetime) :: lifetime
  type(seams_hbond_edge), allocatable :: edges(:)
  real(seams_real), allocatable :: time(:), intermittent(:), continuous(:)
  integer(c_size_t), allocatable :: origins(:)
  character(len=512) :: path
  integer :: i

  path = "input/traj/water-dimer.lammpstrj"
  if (command_argument_count() > 0) call get_command_argument(1, path)
  frame = new_frame()
  call frame%read(trim(path), type_filter=-1_seams_int)
  call frame%directed_hbonds([2_seams_int], [2_seams_int], edges, hydrogen_type=1_seams_int)
  print '(a,i0)', "Directed bonds: ", size(edges)

  ! A synthetic trajectory: the pair exists, disappears, and returns.
  lifetime = new_hbond_lifetime(max_lag=2_seams_int, dt=0.5_seams_real)
  call lifetime%push(edges%donor, edges%acceptor)
  call lifetime%push([integer(seams_int)::], [integer(seams_int)::])
  call lifetime%push(edges%donor, edges%acceptor)
  call lifetime%curve(time, intermittent, continuous, origins)

  print '(a)', "lag(ps) intermittent continuous origins"
  do i = 1, size(time)
    print '(f5.1,2(1x,f12.6),1x,i0)', time(i), intermittent(i), continuous(i), origins(i)
  end do
end program hbond_lifetime_demo
