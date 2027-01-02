# Changelog

All notable changes to the `dseams` fpm package are documented in this file.

The format is [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
The package version follows the seams-core release whose C API it binds.
Changes before 2.14.0 are in the seams-core changelog.

Unreleased notes live in [`changelog.d/`](changelog.d/) and are assembled
by [towncrier](https://towncrier.readthedocs.io/).

<!-- towncrier release notes start -->

## [2.21.1] - 2027-01-02

### Added

- The manual links to its public dashboard, usage figures and citations and lets readers display one sentence per line.
- The module `seams` covers every analysis of the C API that works on a frame or a trajectory.
  New are the mean-squared displacement, reorientation and unwrapped paths, the centres, dipoles and water directions of molecules, the tetrahedral order and the local structure index, the axis and profiles of a pore, the contacts of guests with a framework, densities along a line, the coverage and winding of rings, chordless cycles, single hydrogen bonds, radical cells, and collective variables with states and gradients.
- `frame%positions`, `types`, `ids`, `molecules` and `cell` read a frame back, and `frame%set_positions` moves its atoms.
- `frame%signature` takes `edges`, the shortest and longest edge of a face.
- `frame%soap` takes `route=SEAMS_SOAP_COMPONENT`, the faster route and the default, or `route=SEAMS_SOAP_ANGLE`, which sums over the spherical harmonics of the library, as earlier releases did. The two agree to rounding.
- `seams_c` has an interface for every function of `seams.h`, and a test compares each of them with the header.
- `seams_frame` adds the type-bound procedure `frame%soap`, which returns the SOAP power spectrum of atom `i` in `values(:, i)`, and the `seams_c` module declares the C function `seams_soap_spectrum`. With the optional `jacobian` argument, `frame%soap` also returns the derivatives by the coordinates when `libseams` has the rgdesc backend; other builds of `libseams` refuse that call with `SEAMS_ERR_ARG`.

### Changed

- The package is tested with seams-core 2.21.1, and its version follows it.
  Two local orders take the nearest image in a tilted cell, the local density decides a pair at the cutoff as the neighbour lists do, and calls that promise the same bits keep that promise on ARM. The [notes of the engine](https://github.com/d-SEAMS/seams-core/blob/v2.21.1/CHANGELOG.md) list every change since 2.20.1.


## [2.20.1] - 2026-12-23

### Changed

- The package is tested with seams-core 2.20.1, which takes linkcell 0.8.8. No
  result changes. The
  [engine changelog](https://github.com/d-SEAMS/seams-core/blob/v2.20.1/CHANGELOG.md)
  lists what is new.


## [2.20.0] - 2026-12-22

### Changed

- The package is tested with seams-core 2.20.0. Two atoms are neighbours
  when their nearest images are strictly closer than the cutoff, and a pair
  within rounding of the cutoff is settled exactly from the stored
  coordinates. The list no longer depends on the box origin, the atom
  order or the number of threads. The
  [engine changelog](https://github.com/d-SEAMS/seams-core/blob/v2.20.0/CHANGELOG.md)
  lists the corrections to RDF bins, Steinhardt orders, SOAP and ion
  shells.

### Deprecated

- The Meson option `with_rgsafemath` is deprecated. Every engine has
  rgsafemath, so `enabled` changes nothing and `disabled` stops the setup.


## [2.19.0] - 2026-12-19

### Changed

- Meson reports the rgsafemath version supplied by libseams and checks
  the selected backend when seams.pc declares it. The high-level examples
  also exercise Dot2 and reproducible products.


## [2.18.8] - 2026-12-19

### Changed

- Pin `seams-core` v2.18.8 (pinning `rgsafemath` v0.8.0 and `linkcell` v0.8.7).


## [2.18.7] - 2026-12-19

### Changed

- Pin `seams-core` v2.18.7 (which pins `rgsafemath` v0.7.0, replaces `long double` ring-weight accumulation with 106-bit double-double arithmetic, and disables FP contraction across ring-count, smooth-CV, and Ozaki translation units for cross-architecture bit-for-bit parity), wire `codemeta.json` into `ci/version/files.txt`, and add fresh-process `SEAMS_PRODUCT=ozaki-ii` + `SEAMS_SUM=repro` coverage to Meson (`fortran_high_ozaki`) and CI `fpm test`.


## [2.18.5] - 2026-12-17


### Changed

- Pin `seams-core` v2.18.5 (avoiding `seams_path_nframes` PLT interposition in `bindings/cxx/seams_lang.cpp`).


## [2.18.4] - 2026-12-17


### Changed

- Pin `seams-core` v2.18.4 (with optional `rgsafemath` v0.6.0 backend and `linkcell` v0.8.6).


## [2.18.2] - 2026-12-17


### Changed

- Pin `seams-core` v2.18.2 (optional `rgsafemath` v0.5.3 compensated/Ozaki-II/reproducible backend, `linkcell` v0.8.6) and harmonize TurtleTech repository standards.


## [2.16.4] - 2026-12-08

### Changed

- Migrated Sphinx documentation to Org-mode only and synchronized seams-core lockstep to `v2.16.4`.


## [2.16.3] - 2026-12-05

### Added

- Expose certified periodic Voronoi volumes, surface areas, image-resolved faces
  and vertices through the native Fortran interface.
- Expose directed hydrogen-bond geometry with persistent atom IDs and
  reference-counted streaming intermittent and continuous lifetime curves.


## [2.16.2] - 2026-12-05

### Changed

- Test and document the Fortran interface against the d-SEAMS 2.16.2 engine.


## [2.16.1] - 2026-12-03


### Added

- Add a Fortran tutorial for counting hydrogen bonds in a mixed water frame.
- Teach partial radial distributions and running coordination with a typed Fortran example.


## [2.16.0] - 2026-12-02

### Changed

- Select the matching libseams release in CI, the Meson dependency checks, and the fpm installation examples.


## [2.15.0] - 2026-11-30

### Changed

- Build and test the Fortran interface against libseams 2.15.0.


## [2.14.2] - 2026-11-24

### Added

- A documented, tested release path: `cog.toml` and `towncrier.toml` drive a `cog bump`, `ci/version/files.txt` lists every copy of the version for `python3 -m cogapp` to rewrite, and `docs/orgmode/contributing/developer/release.org` gives the exact steps. A pull request that touches that machinery gets a `release-prepare` dry run.
- A standalone `feature_query` test exercises `has_chemfiles`, `has_readcon` and `probe_directory` on their own, outside `test_readers.f90`, so a future change that removes or breaks that Fortran-only API fails a build instead of only a reader test.
- `has_chemfiles` and `has_readcon` report whether the loaded libseams reads chemfiles trajectories and EON CON files. The readers test reads a CON, a PDB and a GRO when the matching query is true, and skips that read otherwise.
- `probe_directory(dir)` reports, in its allocatable `intent(out)` argument, the directory where `has_chemfiles` and `has_readcon` write their probe file.

### Changed

- The Fortran package builds and tests against seams-core 2.14.2.
- The chemfiles and readcon probes write their file in the first of `TMPDIR`, `TEMP`, `TMP` and the working directory that can be written. A missing or unwritable directory is skipped. When none can be written, the query is false and one diagnostic is printed.
- The once-guard behind `has_chemfiles`/`has_readcon` (`src/dseams_once.c`) now yields the CPU on each spin iteration instead of busy-looping, using C11 `thrd_yield` where `<threads.h>` is available and `sched_yield`/`SwitchToThread` otherwise. A thread that loses the race to run the probe no longer holds a core at full load for however long the one winner's probe takes.
- `has_chemfiles` and `has_readcon` share one in-process once-guard backed by a C-owned `<stdatomic.h>` `atomic_int` (`src/dseams_once.c`) and cache both answers. Every caller but the one that runs the sequential probe blocks until it finishes, so concurrent calls from different threads never race; the earlier cache was a plain module-level pair with no ordering guarantee between its two writes. Probe files are written in a private `0700` directory via a single `O_CREAT|O_EXCL|O_NOFOLLOW` descriptor, with no lock file and no create-close-reopen TOCTOU window; see `docs/orgmode/contributing/developer/faq.org` for the earlier approaches (`pthread_once`, then an exclusive `flock(2)`) this replaced and why.

### Removed

- The Meson options `with_chemfiles` and `with_readcon` are removed. They only defined `SEAMS_HAS_CHEMFILES` and `SEAMS_HAS_READCON`, which the Fortran sources do not read.

### Fixed

- The documented seams-core install command works on a fresh machine: `-Dwith_tests=false` keeps the engine test suite's libraries out of a library-only install.
- The trajectory tutorial is titled "Reading a trajectory" instead of sharing "Fortran" with the API page, the FORD interface sidebar links reach their sections, and the rings page says which indices are 1-based.
- The internal helpers behind the reader probe (`temp_directory`, `usable_env`, `normalize_dir`, `join_dir`, `env_string`, `probe_path`) and behind every text-returning call (`c_to_f`, `copy_key`) are now subroutines with an allocatable `intent(out)` argument, not functions returning `character(len=:), allocatable`. On this project's own CI compiler, gfortran 13.3.0, a `character(len=:), allocatable` function result is not safe to return to a caller running concurrently, on another thread, with any other call anywhere in the process that also returns such a result, including two unrelated calls to two different functions; the same computation expressed as a subroutine with an allocatable argument is not affected. This replaces an earlier fixed-length buffer workaround that only covered the probe's own lock-directory resolution, now removed along with the lock it resolved a directory for.
- `test_no_lock_symlink` no longer prints its "ok" line when the two preconditions for the symlink-planting check (a writable probe directory, `ln(1)`) are missing. Outside CI that is now a real skip (`STOP 77`, reported as SKIP by meson's test harness); under CI, where both preconditions are expected to hold, it is a hard failure instead, so a broken CI runner cannot pass without the check ever running.


## [2.14.1] - 2026-11-19

### Added

- The manual and the FORD reference are published at https://fortran.dseams.info/ from every push to `main`. The README links the site, the engine manual's Fortran page and the Fortran recording.

### Changed

- Pin CI builds, packaging metadata and documentation to seams-core v2.14.1.
- The documentation site moves to https://fortran.dseams.info/.
- The manual is organised as getting started, a user guide, a FORD API reference and development notes. Tutorial pages embed the matching d-SEAMS recordings, and the docs build fails when a public symbol has no generated page.

### Fixed

- Fix Flang 19 builds by declaring the internal handle type public only once.


## [2.14.0] - 2026-11-17

### Added

- The Fortran modules are the `dseams` fpm package at the root of d-SEAMS/dseams-fortran, split out of seams-core with history. Depend on it with `dseams = { git = "https://github.com/d-SEAMS/dseams-fortran", tag = "v2.14.0" }`.
- `fpm test lang_tasks` runs the language-front ice Ih census against `libseams_lang` and fails unless it prints the line every d-SEAMS language front prints.
- `fpm test` reads its trajectories from `input/` in this repository and no longer needs a seams-core checkout beside it.
- `meson.build` is a standalone project: a parent takes `dependency('dseams-fortran')` from it as a subproject, and `-Dseams_libdir` names libseams directories pkg-config cannot resolve.
