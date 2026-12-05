! Copyright (c) d-SEAMS developers
program voronoi_geometry_demo
  use seams
  use, intrinsic :: iso_c_binding, only: c_size_t
  implicit none
  type(seams_frame) :: frame
  type(seams_voronoi_geometry) :: cells
  character(len=512) :: path
  integer :: face
  integer(c_size_t) :: first, last

  path = "input/traj/voronoi-one.lammpstrj"
  if (command_argument_count() > 0) call get_command_argument(1, path)
  frame = new_frame()
  call frame%read(trim(path), type_filter=-1_seams_int)
  call frame%voronoi(cells)
  print '(a,f0.1)', "Volume (angstrom cubed): ", cells%volumes(1)
  print '(a,f0.1)', "Surface area (angstrom squared): ", cells%surface_areas(1)
  print '(a,i0)', "Image faces: ", size(cells%face_areas)
  face = int(cells%site_offsets(1)) + 1
  first = cells%face_offsets(face) + 1
  last = cells%face_offsets(face+1)
  print '(a,i0)', "Vertices on first face: ", last - first + 1
end program voronoi_geometry_demo
