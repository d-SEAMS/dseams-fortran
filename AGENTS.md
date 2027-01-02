# Contributing to dseams-fortran

Working contract for changing `dseams-fortran`. Extended layout, linker discovery, and test-output details live in `docs/maintainer/agent-reference.md`.

## What lives here and what does not

This repository holds the Fortran modules on top of the d-SEAMS C API. The engine, C API (`libseams`, `include/seams.h`), and language-front ABI (`libseams_lang`) live in [d-SEAMS/seams-core](https://github.com/d-SEAMS/seams-core).

- Engine changes (new analyses, changed results, C API symbols/enumerators, readers, `libseams` bugs): change `seams-core` first, then bind here and update `SEAMS_CORE_REF` in `.github/workflows/ci.yml`.
- Fortran changes (`iso_c_binding` interfaces, derived-type methods, error messages, fpm/meson build, docs, examples): change here.
- Never copy engine sources into this tree (only `src/dseams_once.c`, a small `<stdatomic.h>` once-guard owned by this repo, is compiled as C).

## Build and test

Build `seams-core` at `SEAMS_CORE_REF` in a sibling checkout (`bbdir/src/libseams.so` and `bbdir/bindings/libseams_lang.so`), then run from repository root:

```bash
SC=$PWD/../seams-core/bbdir
export FPM_LDFLAGS="-L$SC/src -L$SC/bindings -Wl,-rpath,$SC/src -Wl,-rpath,$SC/bindings"
export LD_LIBRARY_PATH=$SC/src:$SC/bindings
export OMP_NUM_THREADS=1

fpm build && fpm test
fpm run --example cubic
fpm run --example minimal -- input/traj/genice_sI.lammpstrj
(cd examples/downstream && fpm run)

meson setup build/meson -Dseams_libdir=$SC/src,$SC/bindings
meson test -C build/meson --print-errorlogs

fpm build --dump fpm_model.json && fpm publish --show-upload-data
ford ford.md
```

Every check must pass before work is done. Fix code under test; never skip, comment out, loosen, or delete a test unless the pinned behavior intentionally changed.

## When seams.h changes

1. Update `SEAMS_CORE_REF` in `.github/workflows/ci.yml`.
2. Add `bind(C)` interfaces in `src/seams_c.f90` matching argument order, `value` attributes, and kinds.
3. Wrap them in `seams` (`src/seams.f90` interface, `src/seams_methods.f90` or `src/seams_analyses.f90` body) with `stat` and `errmsg`. `test/check_interfaces.py` compares `seams_c` with the header.
4. Test new symbols in `test/test_capi.f90` and `test/test_high.f90`, document them for FORD (`docs/check_api_coverage.py`), and add examples to `docs/api/fortran.md` where needed.
5. Add any new module file to `seams.f90`, `fortran_lib_src`, and the one-file custom target in `meson.build`.

## Commits, changelog, and releases

- Conventional Commits (`feat`, `fix`, `docs`, `test`, `build`, `ci`, `refactor`, `style`, `chore`), one logical change per commit, formatter changes in their own `style:` commit.
- ASCII punctuation in code, docs, and commit messages; present-tense comments stating what/why.
- User-visible changes add a fragment to `changelog.d/` (`<issue>.<type>.md` or `+<slug>.<type>.md`; types: `added`, `changed`, `deprecated`, `removed`, `fixed`, `security`).
- Package version matches `seams-core`. Follow `docs/orgmode/contributing/developer/release.org` (`cog.toml`, `changelog.d/`, and `ci/version/files.txt` driven from `fpm.toml`).

See `docs/maintainer/agent-reference.md` for repository layout, `libseams` discovery rules, and detailed test suite expectations.
