! Copyright (c) d-SEAMS developers
!
!> Shared handle ownership and the stat/errmsg channel.
!!
!! Not a public API. `seams` is the module programs use. A handle is a
!! reference-counted box so a derived-type assignment shares the C
!! pointer and the last finalizer destroys it. Copies are not
!! thread-safe: one handle is used by one thread at a time, which is
!! the rule in `seams.h`.
module seams_support
  use, intrinsic :: iso_c_binding, only: c_ptr, c_null_ptr, c_associated, c_char, &
    c_null_char, c_size_t, c_int, c_f_pointer, c_loc
  use seams_kinds, only: seams_int, seams_real
  use seams_c, only: seams_handle_error, seams_last_error, seams_system_destroy, &
    seams_neighbours_destroy, seams_rings_destroy, seams_cages_destroy, &
    seams_fingerprint_destroy, seams_brine_destroy, seams_hbond_tcf_destroy, &
    seams_msd_destroy, seams_reorient_destroy, seams_cv_destroy, SEAMS_OK, SEAMS_ERR_NULL, &
    SEAMS_ERR_ARG
  implicit none
  private

  public :: handle_box, handle_acquire, handle_release, handle_share, handle_get
  public :: c_to_f, f_to_c, check_status, copy_key
  public :: opt_real, opt_int, opt_flag, open_raw, pack_optional, pack_weights, zero_based, shape_ok
  public :: real_address, int_address, size_address, optional_address

  integer, parameter, public :: kind_system = 1
  integer, parameter, public :: kind_neighbours = 2
  integer, parameter, public :: kind_rings = 3
  integer, parameter, public :: kind_cages = 4
  integer, parameter, public :: kind_topo = 5
  integer, parameter, public :: kind_brine = 6
  integer, parameter, public :: kind_hbond_tcf = 7
  integer, parameter, public :: kind_displacement = 8
  integer, parameter, public :: kind_reorientation = 9
  integer, parameter, public :: kind_collective = 10

  type :: handle_box
    type(c_ptr) :: raw = c_null_ptr
    integer :: refcount = 0
    integer :: kind = 0
    !> States of a collective-variable workspace. The C API tells their number only
    !! together with a frame.
    integer :: states = 0
  end type handle_box

  interface
    function strlen(s) bind(C, name="strlen")
      import :: c_ptr, c_size_t
      type(c_ptr), value :: s
      integer(c_size_t) :: strlen
    end function
  end interface

contains

  !> Allocate a box that owns `raw`. The first owner holds refcount 1.
  subroutine handle_acquire(box, raw, kind)
    type(handle_box), pointer, intent(out) :: box
    type(c_ptr), intent(in) :: raw
    integer, intent(in) :: kind
    allocate(box)
    box%raw = raw
    box%refcount = 1
    box%kind = kind
  end subroutine handle_acquire

  !> Drop one owner. The last owner destroys the C handle.
  subroutine handle_release(box)
    type(handle_box), pointer, intent(inout) :: box
    if (.not. associated(box)) return
    box%refcount = box%refcount - 1
    if (box%refcount > 0) then
      box => null()
      return
    end if
    if (c_associated(box%raw)) then
      select case (box%kind)
      case (kind_system)
        call seams_system_destroy(box%raw)
      case (kind_neighbours)
        call seams_neighbours_destroy(box%raw)
      case (kind_rings)
        call seams_rings_destroy(box%raw)
      case (kind_cages)
        call seams_cages_destroy(box%raw)
      case (kind_topo)
        call seams_fingerprint_destroy(box%raw)
      case (kind_brine)
        call seams_brine_destroy(box%raw)
      case (kind_hbond_tcf)
        call seams_hbond_tcf_destroy(box%raw)
      case (kind_displacement)
        call seams_msd_destroy(box%raw)
      case (kind_reorientation)
        call seams_reorient_destroy(box%raw)
      case (kind_collective)
        call seams_cv_destroy(box%raw)
      end select
      box%raw = c_null_ptr
    end if
    deallocate(box)
    box => null()
  end subroutine handle_release

  !> Share `rhs` with `lhs`, or release `lhs` when `rhs` is disassociated.
  subroutine handle_share(lhs, rhs)
    type(handle_box), pointer, intent(inout) :: lhs
    type(handle_box), pointer, intent(in) :: rhs
    if (associated(lhs, rhs)) return
    call handle_release(lhs)
    if (associated(rhs)) then
      lhs => rhs
      lhs%refcount = lhs%refcount + 1
    else
      lhs => null()
    end if
  end subroutine handle_share

  !> The C pointer, or `c_null_ptr` when the box is closed.
  function handle_get(box) result(raw)
    type(handle_box), pointer, intent(in) :: box
    type(c_ptr) :: raw
    if (.not. associated(box)) then
      raw = c_null_ptr
    else
      raw = box%raw
    end if
  end function handle_get

  !> Copy a C string. A null pointer becomes an empty Fortran string.
  !!
  !! A SUBROUTINE with an allocatable intent(out) argument, not a
  !! FUNCTION returning allocatable character(len=:), on purpose: see
  !! the comment on temp_directory in seams_methods.f90 for the
  !! gfortran 13.3.0 defect this avoids. c_to_f backs version_text,
  !! label_name, status_text and check_status's error message, all of
  !! which a caller can reach from more than one thread at once (on
  !! different handles, or not needing a handle at all), so this is
  !! not only the probe's problem.
  subroutine c_to_f(ptr, text)
    type(c_ptr), intent(in) :: ptr
    character(len=:), allocatable, intent(out) :: text
    character(kind=c_char), pointer :: chars(:)
    integer :: i, n
    if (.not. c_associated(ptr)) then
      text = ""
      return
    end if
    n = int(strlen(ptr))
    allocate(character(len=n) :: text)
    if (n == 0) return
    call c_f_pointer(ptr, chars, [n])
    do i = 1, n
      text(i:i) = chars(i)
    end do
  end subroutine c_to_f

  !> NUL-terminated copy of a Fortran string.
  function f_to_c(text) result(buf)
    character(len=*), intent(in) :: text
    character(kind=c_char), allocatable :: buf(:)
    integer :: i, n
    n = len_trim(text)
    allocate(buf(n + 1))
    do i = 1, n
      buf(i) = text(i:i)
    end do
    buf(n + 1) = c_null_char
  end function f_to_c

  !> Turn a queried C buffer into a Fortran string of length `n`.
  !!
  !! A SUBROUTINE with an allocatable intent(out) argument, for the
  !! same reason c_to_f above is one.
  subroutine copy_key(buf, n, text)
    character(kind=c_char), intent(in) :: buf(:)
    integer, intent(in) :: n
    character(len=:), allocatable, intent(out) :: text
    integer :: i
    allocate(character(len=n) :: text)
    do i = 1, n
      text(i:i) = buf(i)
    end do
  end subroutine copy_key

  !> Intrinsic-style status. With neither `stat` nor `errmsg`, a failure stops.
  !!
  !! `code` 0 clears both arguments when they are present. A positive code
  !! stores the handle detail, or `detail` when that is present. The program
  !! stops only when the caller did not ask to receive the failure.
  subroutine check_status(code, handle, stat, errmsg, detail)
    integer(c_int), intent(in) :: code
    type(c_ptr), intent(in) :: handle
    integer(c_int), intent(out), optional :: stat
    character(len=:), allocatable, intent(out), optional :: errmsg
    character(len=*), intent(in), optional :: detail
    character(len=:), allocatable :: message
    if (code == SEAMS_OK) then
      if (present(stat)) stat = 0_c_int
      if (present(errmsg)) errmsg = ""
      return
    end if
    if (present(detail)) then
      message = detail
    else if (c_associated(handle)) then
      call c_to_f(seams_handle_error(handle), message)
    else
      call c_to_f(seams_last_error(), message)
    end if
    if (len(message) == 0) message = "seams call failed"
    if (present(stat)) stat = code
    if (present(errmsg)) errmsg = message
    if (.not. present(stat) .and. .not. present(errmsg)) error stop message
  end subroutine check_status

  !> The value of an optional argument, or `fallback`.
  function opt_real(value, fallback) result(out)
    real(seams_real), intent(in), optional :: value
    real(seams_real), intent(in) :: fallback
    real(seams_real) :: out
    if (present(value)) then
      out = value
    else
      out = fallback
    end if
  end function opt_real

  !> The value of an optional argument, or `fallback`, as a C integer.
  function opt_int(value, fallback) result(out)
    integer(seams_int), intent(in), optional :: value
    integer(seams_int), intent(in) :: fallback
    integer(c_int) :: out
    if (present(value)) then
      out = int(value, c_int)
    else
      out = int(fallback, c_int)
    end if
  end function opt_int

  !> One or zero for an optional flag, or for `fallback`.
  function opt_flag(value, fallback) result(out)
    logical, intent(in), optional :: value
    logical, intent(in) :: fallback
    integer(c_int) :: out
    logical :: chosen
    if (present(value)) then
      chosen = value
    else
      chosen = fallback
    end if
    if (chosen) then
      out = 1_c_int
    else
      out = 0_c_int
    end if
  end function opt_flag

  !> The C pointer of an open handle. A closed one reports `what` and gives null.
  function open_raw(box, stat, errmsg, what) result(raw)
    type(handle_box), pointer, intent(in) :: box
    integer(seams_int), intent(out), optional :: stat
    character(len=:), allocatable, intent(out), optional :: errmsg
    character(len=*), intent(in) :: what
    type(c_ptr) :: raw
    raw = handle_get(box)
    if (.not. c_associated(raw)) then
      call check_status(int(SEAMS_ERR_NULL, c_int), c_null_ptr, stat, errmsg, trim(what)//" is closed")
    end if
  end function open_raw

  !> A C copy of one integer for each of `n` atoms, or a null pointer.
  function pack_optional(n, values, buf, ptr, stat, errmsg, what) result(ok)
    integer, intent(in) :: n
    integer(seams_int), intent(in), optional :: values(:)
    integer(c_int), allocatable, target, intent(out) :: buf(:)
    type(c_ptr), intent(out) :: ptr
    integer(seams_int), intent(out), optional :: stat
    character(len=:), allocatable, intent(out), optional :: errmsg
    character(len=*), intent(in) :: what
    logical :: ok
    ok = .true.
    ptr = c_null_ptr
    if (.not. present(values)) return
    if (size(values) /= n) then
      ok = .false.
      call check_status(int(SEAMS_ERR_ARG, c_int), c_null_ptr, stat, errmsg, trim(what)//" length is not the atom count")
      return
    end if
    allocate(buf(n))
    buf = int(values, c_int)
    if (n > 0) ptr = c_loc(buf)
  end function pack_optional

  !> Whether points are the columns of an array with three rows.
  function shape_ok(xyz, stat, errmsg) result(ok)
    real(seams_real), intent(in) :: xyz(:, :)
    integer(seams_int), intent(out), optional :: stat
    character(len=:), allocatable, intent(out), optional :: errmsg
    logical :: ok
    ok = size(xyz, 1) == 3
    if (.not. ok) then
      call check_status(int(SEAMS_ERR_ARG, c_int), c_null_ptr, stat, errmsg, "xyz must have shape (3, n)")
    end if
  end function shape_ok

  !> A C copy of one number for each of `n` atoms, or a null pointer.
  function pack_weights(n, values, buf, ptr, length, stat, errmsg, what) result(ok)
    integer, intent(in) :: n
    real(seams_real), intent(in), optional :: values(:)
    real(seams_real), allocatable, target, intent(out) :: buf(:)
    type(c_ptr), intent(out) :: ptr
    integer(c_size_t), intent(out) :: length
    integer(seams_int), intent(out), optional :: stat
    character(len=:), allocatable, intent(out), optional :: errmsg
    character(len=*), intent(in) :: what
    logical :: ok
    ok = .true.
    ptr = c_null_ptr
    length = 0_c_size_t
    if (.not. present(values)) return
    if (size(values) /= n) then
      ok = .false.
      call check_status(SEAMS_ERR_ARG, c_null_ptr, stat, errmsg, trim(what)//" length is not the atom count")
      return
    end if
    buf = values
    if (n > 0) ptr = c_loc(buf)
    length = int(n, c_size_t)
  end function pack_weights

  !> The zero-based places of atoms that are counted from one, or a null
  !! pointer for every atom.
  function zero_based(n, atoms, buf, ptr, length, stat, errmsg, what) result(ok)
    integer, intent(in) :: n
    integer(seams_int), intent(in), optional :: atoms(:)
    integer(c_int), allocatable, target, intent(out) :: buf(:)
    type(c_ptr), intent(out) :: ptr
    integer(c_size_t), intent(out) :: length
    integer(seams_int), intent(out), optional :: stat
    character(len=:), allocatable, intent(out), optional :: errmsg
    character(len=*), intent(in) :: what
    logical :: ok
    ok = .true.
    ptr = c_null_ptr
    length = 0_c_size_t
    if (.not. present(atoms)) return
    if (any(atoms < 1) .or. any(atoms > n)) then
      ok = .false.
      call check_status(SEAMS_ERR_ARG, c_null_ptr, stat, errmsg, trim(what)//" names an atom outside the frame")
      return
    end if
    buf = atoms - 1
    if (size(buf) > 0) ptr = c_loc(buf)
    length = size(buf, kind=c_size_t)
  end function zero_based

  !> The address of `n` reals of an array of any rank, or a null pointer for none.
  function real_address(values, n) result(ptr)
    real(seams_real), target, intent(in) :: values(*)
    integer(c_size_t), intent(in) :: n
    type(c_ptr) :: ptr
    ptr = c_null_ptr
    if (n > 0) ptr = c_loc(values(1))
  end function real_address

  !> The address of `n` integers of an array of any rank, or a null pointer for none.
  function int_address(values, n) result(ptr)
    integer(seams_int), target, intent(in) :: values(*)
    integer(c_size_t), intent(in) :: n
    type(c_ptr) :: ptr
    ptr = c_null_ptr
    if (n > 0) ptr = c_loc(values(1))
  end function int_address

  !> The address of `n` C sizes, or a null pointer for none.
  function size_address(values, n) result(ptr)
    integer(c_size_t), target, intent(in) :: values(*)
    integer(c_size_t), intent(in) :: n
    type(c_ptr) :: ptr
    ptr = c_null_ptr
    if (n > 0) ptr = c_loc(values(1))
  end function size_address

  !> The address and length of a vector, or a null pointer and zero when it is absent.
  subroutine optional_address(values, ptr, length)
    real(seams_real), contiguous, target, intent(in), optional :: values(:)
    type(c_ptr), intent(out) :: ptr
    integer(c_size_t), intent(out) :: length
    ptr = c_null_ptr
    length = 0_c_size_t
    if (.not. present(values)) return
    length = size(values, kind=c_size_t)
    ptr = real_address(values, length)
  end subroutine optional_address
end module seams_support
