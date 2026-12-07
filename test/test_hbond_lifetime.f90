! Copyright (c) d-SEAMS developers
program test_hbond_lifetime
  use seams
  use, intrinsic :: iso_c_binding, only: c_size_t
  implicit none
  type(seams_frame) :: frame
  type(seams_hbond_lifetime) :: lifetime, copy
  type(seams_hbond_edge), allocatable :: edges(:)
  real(seams_real), allocatable :: time(:), intermittent(:), continuous(:)
  real(seams_real) :: tau_c_int, tau_c_exp, tau_s_int, tau_s_exp
  integer(c_size_t), allocatable :: origins(:)
  integer(seams_int) :: stat
  character(len=512) :: root
  character(len=:), allocatable :: err
  character(len=512) :: path

  root = "."
  if (command_argument_count() > 0) call get_command_argument(1, root)
  path = trim(root)//"/input/traj/water-dimer.lammpstrj"
  call set_num_threads(1_seams_int)
  frame = new_frame()
  call frame%read(trim(path), type_filter=-1_seams_int)
  call frame%directed_hbonds([2_seams_int], [2_seams_int], edges, hydrogen_type=1_seams_int)
  if (size(edges) /= 1) error stop "one directed bond"
  if (edges(1)%donor /= 11 .or. edges(1)%hydrogen /= 12 .or. edges(1)%acceptor /= 21) &
    error stop "persistent atom IDs"
  if (abs(edges(1)%d_da - 2.8_seams_real) > 1e-12_seams_real) error stop "donor-acceptor distance"
  if (abs(edges(1)%d_ah - 1.8_seams_real) > 1e-12_seams_real) error stop "acceptor-hydrogen distance"
  if (abs(edges(1)%angle) > 1e-10_seams_real) error stop "angle"

  lifetime = new_hbond_lifetime(2_seams_int, 0.5_seams_real)
  call lifetime%push([11_seams_int, 11_seams_int], [21_seams_int, 21_seams_int])
  call lifetime%push([integer(seams_int)::], [integer(seams_int)::])
  call lifetime%push(edges%donor, edges%acceptor)
  copy = lifetime
  call lifetime%close()
  call copy%curve(time, intermittent, continuous, origins)
  if (size(time) /= 3) error stop "lag count"
  if (any(abs(time - [0.0_seams_real, 0.5_seams_real, 1.0_seams_real]) > 1e-12_seams_real)) &
    error stop "lag time"
  if (any(abs(intermittent - [1.0_seams_real, 0.0_seams_real, 1.0_seams_real]) > 1e-12_seams_real)) &
    error stop "intermittent"
  if (any(abs(continuous - [1.0_seams_real, 0.0_seams_real, 0.0_seams_real]) > 1e-12_seams_real)) &
    error stop "continuous"
  if (any(origins /= [3_c_size_t, 2_c_size_t, 1_c_size_t])) error stop "origins"
  call copy%fit(tau_c_int, tau_c_exp, tau_s_int, tau_s_exp)
  if (.not. (tau_c_int >= 0.0_seams_real .and. tau_s_int >= 0.0_seams_real)) &
    error stop "fit lifetimes"
  call copy%push([11_seams_int], [integer(seams_int)::], stat=stat, errmsg=err)
  if (stat /= SEAMS_ERR_ARG) error stop "shape validation"
  call copy%close()
  lifetime = new_hbond_lifetime(-1_seams_int, 0.5_seams_real, stat=stat, errmsg=err)
  if (stat /= SEAMS_ERR_RANGE) error stop "negative lag"
  print *, "native hydrogen-bond geometry and lifetime passed"
end program test_hbond_lifetime
