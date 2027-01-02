# dseams-fortran agent reference

Extended layout, `libseams` discovery, and test suite notes complementing the root contributor guide.

## Repository layout

| Path | Contents |
|---|---|
| `fpm.toml` | Root `dseams` fpm package (library, tests, examples) |
| `src/seams_kinds.f90` | `seams_real`, `seams_int`, checked against C kinds |
| `src/seams_c.f90` | `seams_c`, `bind(C)` image of `seams.h` |
| `src/seams_support.f90` | Reference-counted handle box (internal) |
| `src/seams.f90` | `seams`, the derived-type API: types, constants and the interface of every procedure |
| `src/seams_methods.f90`, `src/seams_analyses.f90` | The two submodules with the procedure bodies. The second has molecules, paths, pores, local order, rings and collective variables |
| `src/dseams_once.c` | In-process `<stdatomic.h>` CAS once-guard for feature probes (`has_chemfiles`/`has_readcon`) |
| `seams.f90` | Single-file include wrapper; fpm and meson must not compile it alongside `src/` |
| `test/` | `check_dseams`, `test_capi`, `test_high`, `test_analyses` (every analysis against its definition), `check_interfaces.py` (`seams_c` against `seams.h`), `test_hbond_lifetime`, `test_voronoi`, `test_soap`, `lang_tasks`, `test_readers`, `test_feature_query`, `test_thread_safety`, `test_no_lock_symlink` |
| `example/`, `examples/downstream/` | The programs that the manual shows, and a path-dependency consumer project |
| `input/` | Trajectories copied from `seams-core` |
| `meson.build`, `meson.options` | Standalone meson project exporting `dependency('dseams-fortran')` |
| `docs/`, `ford.md` | User manual, FORD API coverage check, FORD settings (`build/ford`) |
| `packaging/fpm/registry.toml` | Stanza for the fortran-lang fpm registry |
| `changelog.d/`, `.github/workflows/ci.yml` | Towncrier fragments and CI workflow |

## How builds find libseams

Both fpm and meson link `-lseams` (`lang_tasks` also links `-lseams_lang`) and compile `src/dseams_once.c` (fpm picks up `src/*.c` automatically; meson builds a small `static_library`).

- fpm: pass library search path and rpath via `FPM_LDFLAGS` (e.g. `FPM_LDFLAGS="-L$PREFIX/lib -Wl,-rpath,$PREFIX/lib"`). Because a meson install of `seams-core` leaves loaded dependencies without a RUNPATH, set `LD_LIBRARY_PATH=$PREFIX/lib` too.
- meson: resolves pkg-config `seams` and `seams-lang` (link flags only, dropping C compile flags); fall back to `-Dseams_libdir=dir1,dir2` when pkg-config is unavailable.
- CI builds `SEAMS_CORE_REPOSITORY` at `SEAMS_CORE_REF` from `.github/workflows/ci.yml`.

## Expected test output details

- Sibling engine build: `git -C ../seams-core checkout "$SEAMS_CORE_REF" && (cd ../seams-core && pixi run meson setup bbdir && pixi run ninja -C bbdir)`.
- `fpm test` prints `dseams fortran ok`, `fortran ok`, `fortran high ok`, `lang_tasks` (`pairs 512 rings 0 0 0 0 0 0 256 chill 0 128 0 0 0 0 0 0 0`), `readers` (`has_chemfiles`, `has_readcon`, `read`/`skip` for `con`/`pdb`/`gro`, `fortran readers ok`).
- `feature_query` verifies `has_chemfiles`/`has_readcon` from a standalone consumer (`fortran feature query ok`) and does not build against older `seams.mod`.
- `thread_safety` runs 16 barrier-synchronized POSIX threads calling `has_chemfiles`/`has_readcon` in alternating orders (`fortran thread safety ok`).
- `no_lock_symlink` places symlinks at legacy lock/probe paths via `symlink(2)` and verifies the target file is untouched (`fortran no lock symlink ok`).
- Meson additionally checks the single-file `seams.f90` build, `fortran_doc_build` (compiles commands from `README.md` and `docs/user-guide/howto/build.rst`), and three isolated `readers` runs varying `TMPDIR`, `TEMP`, and `TMP`.
