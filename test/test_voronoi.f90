! Copyright (c) d-SEAMS developers
program test_voronoi
  use seams
  use, intrinsic :: iso_c_binding, only: c_size_t
  implicit none
  type(seams_frame) :: frame
  type(seams_voronoi_geometry) :: cells
  integer(seams_int) :: stat
  integer :: i, expected(3, 6)
  character(len=512) :: root

  root = "."
  if (command_argument_count() > 0) call get_command_argument(1, root)
  frame = new_frame()
  call frame%read(trim(root)//"/input/traj/voronoi-one.lammpstrj", type_filter=-1_seams_int)
  call frame%voronoi(cells)
  if (size(cells%volumes) /= 1) error stop "one cell"
  if (abs(cells%volumes(1) - 27.0_seams_real) > 1e-12_seams_real) error stop "volume"
  if (abs(cells%surface_areas(1) - 54.0_seams_real) > 1e-12_seams_real) error stop "area"
  if (any(cells%site_offsets /= [0_c_size_t, 6_c_size_t])) error stop "site offsets"
  if (size(cells%face_areas) /= 6) error stop "six faces"
  if (any(abs(cells%face_areas - 9.0_seams_real) > 1e-12_seams_real)) error stop "face area"
  if (any(cells%neighbours /= 1)) error stop "neighbour index"
  expected = reshape([-1,0,0, 1,0,0, 0,-1,0, 0,1,0, 0,0,-1, 0,0,1], [3,6])
  if (any(shape(cells%shifts) /= [3,6])) error stop "shift shape"
  do i = 1, 6
    if (.not. any(all(cells%shifts == spread(expected(:,i), 2, 6), dim=1))) error stop "image shift"
  end do
  if (any(cells%face_offsets /= [(int(i,c_size_t)*4_c_size_t, i=0,6)])) error stop "face offsets"
  if (any(shape(cells%vertex_offsets) /= [3,24])) error stop "vertex shape"
  if (any(abs(cells%vertex_offsets) > 1.5_seams_real + 1e-12_seams_real)) error stop "vertices"
  call frame%voronoi(cells, seed_radius=-1.0_seams_real, stat=stat)
  if (stat /= SEAMS_ERR_RANGE) error stop "invalid seed radius"
  print *, "native Fortran periodic Voronoi geometry passed"
end program test_voronoi
