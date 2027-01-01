! Copyright (c) d-SEAMS developers
! SOAP power spectra with the backend of the linked libseams, on eight atoms
! of two types without symmetry in a tilted cell.
program test_soap
  use seams
  implicit none
  integer, parameter :: n = 8, channels = 3, top = 2
  ! Entries of one atom for one set of channels, and for a set of each type.
  integer, parameter :: one_set = 6 * (top + 1), two_sets = 21 * (top + 1)
  real(seams_real), parameter :: cutoff = 2.9_seams_real, sigma = 0.5_seams_real
  real(seams_real), parameter :: box(9) = [-0.3_seams_real, 0.4_seams_real, 0.2_seams_real, &
    7.0_seams_real, 6.5_seams_real, 6.0_seams_real, 1.5_seams_real, -0.8_seams_real, 1.1_seams_real]
  integer(seams_int), parameter :: types(n) = [1, 2, 1, 2, 2, 1, 1, 2]
  type(seams_frame) :: frame
  real(seams_real) :: lattice(3, 3), places(3, n), xyz(3, n), want(one_set, n)
  real(seams_real), allocatable :: values(:, :), again(:, :), jacobian(:, :, :, :)
  character(len=:), allocatable :: err
  integer(seams_int) :: stat, again_stat
  integer :: i

  places = reshape([0.07_seams_real, 0.11_seams_real, 0.05_seams_real, &
    0.52_seams_real, 0.18_seams_real, 0.31_seams_real, &
    0.23_seams_real, 0.61_seams_real, 0.44_seams_real, &
    0.81_seams_real, 0.47_seams_real, 0.73_seams_real, &
    0.35_seams_real, 0.83_seams_real, 0.88_seams_real, &
    0.66_seams_real, 0.92_seams_real, 0.15_seams_real, &
    0.12_seams_real, 0.29_seams_real, 0.69_seams_real, &
    0.44_seams_real, 0.38_seams_real, 0.97_seams_real], [3, n])
  lattice = 0.0_seams_real
  do i = 1, 3
    lattice(i, i) = box(3 + i)
  end do
  lattice(1, 2) = box(7)
  lattice(1, 3) = box(8)
  lattice(2, 3) = box(9)
  xyz = matmul(lattice, places) + spread(box(1:3), 2, n)

  frame = new_frame()
  call frame%soap(values, stat=stat, errmsg=err)
  if (stat /= SEAMS_ERR_STATE .or. allocated(values)) error stop "a frame without atoms"
  call frame%set_frame(xyz, box, types=types)
  values = spectra(xyz)
  if (size(values, 1) == one_set) then
    do i = 1, n
      want(:, i) = pair_sum(i)
    end do
    call alike(values, want, 1.0e-10_seams_real, "the sum over pairs of neighbours")
  else if (size(values, 1) /= two_sets) then
    ! rgdesc has channels for each type and radial functions of its own.
    error stop "entries of one atom"
  end if
  again = spectra(xyz + spread(lattice(:, 1) - lattice(:, 3), 2, n))
  call alike(again, values, 1.0e-10_seams_real, "atoms moved by a lattice vector")

  call frame%soap(values)
  call frame%soap(again, n_max=4_seams_int, l_max=4_seams_int, cutoff=3.5_seams_real, &
    sigma=0.5_seams_real)
  if (any(shape(values) /= shape(again))) error stop "shape for the defaults"
  if (any(values /= again)) error stop "defaults"

  call frame%soap(again, route=SEAMS_SOAP_PROCESS)
  if (any(values /= again)) error stop "default route"
  do i = SEAMS_SOAP_COMPONENT, SEAMS_SOAP_ANGLE
    call frame%soap(again, route=int(i, seams_int), stat=stat)
    if (size(spectra(xyz), 1) == two_sets) then
      if (stat /= SEAMS_ERR_ARG .or. allocated(again)) error stop "route of rgdesc"
    else
      if (stat /= SEAMS_OK) error stop "status of a route"
      call alike(again, values, 1.0e-14_seams_real, "the two routes")
    end if
  end do
  call frame%soap(again, route=3_seams_int, stat=stat)
  if (stat /= SEAMS_ERR_ARG .or. allocated(again)) error stop "no such route"

  call frame%soap(values, jacobian, n_max=int(channels, seams_int), l_max=int(top, seams_int), &
    cutoff=cutoff, sigma=sigma, stat=stat, errmsg=err)
  if (stat == SEAMS_OK) then
    call check_slopes()
  else
    if (stat /= SEAMS_ERR_ARG .or. len(err) == 0) error stop "status of refused derivatives"
    if (allocated(values) .or. allocated(jacobian)) error stop "arrays of a refused call"
    if (size(spectra(xyz), 1) /= one_set) error stop "derivatives from rgdesc"
  end if
  ! The status and the message come before the route.
  call frame%soap(values, jacobian, int(channels, seams_int), int(top, seams_int), &
    cutoff, sigma, again_stat, err, SEAMS_SOAP_PROCESS)
  if (again_stat /= stat) error stop "arguments by position"

  call frame%soap(values, n_max=0_seams_int, stat=stat)
  if (stat /= SEAMS_ERR_ARG .or. allocated(values)) error stop "no radial function"
  ! The width is a number, and no memory holds the array for eight atoms.
  call frame%soap(values, n_max=10000000_seams_int, l_max=1000_seams_int, stat=stat)
  if (stat /= SEAMS_ERR_NOMEM .or. allocated(values)) error stop "spectra beyond the memory"
  call frame%close()
  call frame%soap(values, stat=stat)
  if (stat /= SEAMS_ERR_NULL) error stop "a closed frame"
  print *, "fortran soap ok"

contains

  ! The spectra of the atoms at these places.
  function spectra(at) result(rows)
    real(seams_real), intent(in) :: at(3, n)
    real(seams_real), allocatable :: rows(:, :)
    type(seams_frame) :: moved
    moved = new_frame()
    call moved%set_frame(at, box, types=types)
    call moved%soap(rows, n_max=int(channels, seams_int), l_max=int(top, seams_int), &
      cutoff=cutoff, sigma=sigma)
    if (size(rows, 2) /= n) error stop "one column for each atom"
  end function spectra

  ! Every number is within a part of the largest one.
  subroutine alike(got, wanted, part, what)
    real(seams_real), intent(in) :: got(:, :), wanted(:, :), part
    character(len=*), intent(in) :: what
    if (any(shape(got) /= shape(wanted))) error stop "shape of the spectra"
    if (.not. maxval(abs(wanted)) > 0.0_seams_real) error stop "spectra of zeros"
    if (any(.not. abs(got - wanted) <= part * maxval(abs(wanted)))) then
      print *, what, maxval(abs(got - wanted)), maxval(abs(wanted))
      error stop "spectra differ"
    end if
  end subroutine alike

  ! The built-in spectrum of one atom by the addition theorem: the products of
  ! spherical harmonics become a sum over pairs of neighbours.
  function pair_sum(atom) result(row)
    integer, intent(in) :: atom
    real(seams_real) :: row(one_set)
    real(seams_real), parameter :: pi = acos(-1.0_seams_real)
    real(seams_real) :: along(3, 27 * n), radial(channels, 27 * n)
    real(seams_real) :: apart(3), length, x, legendre(0:top), total(0:top)
    integer :: found, other, a, b, c, k, first, second, entry
    found = 0
    do other = 1, n
      do a = -1, 1
        do b = -1, 1
          do c = -1, 1
            apart = xyz(:, other) - xyz(:, atom) + matmul(lattice, real([a, b, c], seams_real))
            length = norm2(apart)
            if (length > 0.0_seams_real .and. length < cutoff) then
              found = found + 1
              along(:, found) = apart / length
              do k = 1, channels
                radial(k, found) = &
                  exp(-((length - (k - 0.5_seams_real) * cutoff / channels) / sigma)**2)
              end do
            end if
          end do
        end do
      end do
    end do
    entry = 0
    do first = 1, channels
      do second = first, channels
        total = 0.0_seams_real
        do a = 1, found
          do b = 1, found
            x = dot_product(along(:, a), along(:, b))
            legendre = [1.0_seams_real, x, 1.5_seams_real * x * x - 0.5_seams_real]
            total = total + radial(first, a) * radial(second, b) * legendre
          end do
        end do
        do k = 0, top
          entry = entry + 1
          row(entry) = (2 * k + 1) / (4 * pi) * total(k)
        end do
      end do
    end do
  end function pair_sum

  ! The derivatives against central differences.
  subroutine check_slopes()
    real(seams_real), parameter :: step = 1.0e-5_seams_real
    real(seams_real), allocatable :: difference(:, :)
    real(seams_real) :: at(3, n)
    integer :: atom, k
    call alike(values, spectra(xyz), 1.0e-13_seams_real, "values beside the derivatives")
    if (any(shape(jacobian) /= [3, n, size(values, 1), n])) error stop "shape of the derivatives"
    do atom = 1, n
      do k = 1, 3
        at = xyz
        at(k, atom) = xyz(k, atom) + step
        difference = spectra(at)
        at(k, atom) = xyz(k, atom) - step
        difference = (difference - spectra(at)) / (2 * step)
        if (any(abs(jacobian(k, atom, :, :) - difference) > &
            1.0e-6_seams_real * maxval(abs(jacobian)))) error stop "derivatives differ"
      end do
    end do
  end subroutine check_slopes
end program test_soap
