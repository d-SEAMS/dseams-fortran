#!/usr/bin/env python3
# Copyright (c) d-SEAMS developers
"""Compare every interface of src/seams_c.f90 with its declaration in seams.h.

usage: check_interfaces.py seams.h

A function of the header without an interface is an error too, unless it is deprecated.

The compiler cannot see the C side of an interface, so a wrong count, order or kind
of argument passes silently and writes to memory that the caller does not own.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

SOURCE = Path(__file__).resolve().parents[1] / "src" / "seams_c.f90"
NUMBERS = {"int": "integer(c_int)", "size_t": "integer(c_size_t)", "double": "real(c_double)"}
VALUES = {**NUMBERS, "seams_status": "integer(c_int)", "seams_quench_callback": "type(c_funptr)"}
REFERENCES = {**NUMBERS, "char": "character(kind=c_char)"}


def c_functions(header: str) -> dict[str, tuple[str, list[tuple[str, str]]]]:
    """Name to return type and (type, name) of each argument."""
    text = re.sub(r"/\*.*?\*/", " ", header, flags=re.S)
    found = {}
    for kind, name, arguments in re.findall(
        r"SEAMS_API\s+([\w\s*]+?)\s*\b(seams_\w+)\s*\(([^;]*)\)\s*(?:SEAMS_\w+(?:\([^)]*\))?\s*)*;", text
    ):
        pairs = []
        for argument in " ".join(arguments.split()).split(","):
            argument = argument.replace("const ", "").strip()
            if argument in ("", "void"):
                continue
            base, stars, word, array = re.fullmatch(r"(\w+)\s*(\**)\s*(\w+)\s*((?:\[\d*\])?)", argument).groups()
            pairs.append((base + "*" * (len(stars) + bool(array)), word))
        found[name] = (kind.replace("const ", "").replace(" ", ""), pairs)
    return found


def fortran_functions(source: str) -> dict[str, tuple[str, list[tuple[str, str, bool, bool]]]]:
    """C name to result type and (name, type, by value, is an array) of each argument."""
    text = re.sub(r"&\s*\n\s*&?", " ", re.sub(r"!.*", "", source))
    found = {}
    pattern = r"^\s*(function|subroutine) (\w+)\s*\(([^)]*)\)([^\n]*)\n(.*?)^\s*end \1"
    for kind, name, arguments, rest, body in re.findall(pattern, text, re.M | re.S):
        bound = re.search(r'bind\(C, name="(\w+)"\)', rest, re.I)
        if bound is None:
            continue
        declared = {}
        for left, right in re.findall(r"^\s*([^:\n]+?)\s*::\s*([^\n]+)$", body, re.M):
            base, by_value = left.split(", ")[0], bool(re.search(r"\bvalue\b", left))
            for word, shape in re.findall(r"(\w+)\s*(\([^)]*\))?", right):
                declared[word] = (base, by_value, bool(shape))
        result = re.search(r"result\((\w+)\)", rest)
        out = "void" if kind == "subroutine" else declared[result.group(1) if result else name][0]
        names = [word.strip() for word in arguments.split(",") if word.strip()]
        found[bound.group(1)] = (out, [(word, *declared[word]) for word in names])
    return found


def argument_problem(c_type: str, base: str, by_value: bool, is_array: bool, before_length: bool) -> str | None:
    """What is wrong with one argument, or None."""
    if not c_type.endswith("*"):
        want = VALUES.get(c_type)
        return None if by_value and base == want else f"is {c_type}, not {base}{'' if by_value else ' by reference'}"
    if base == "type(c_ptr)":
        return None if by_value or c_type.endswith("**") else f"is {c_type}, not the address of a pointer"
    if by_value:
        return f"is {c_type}, not a value"
    want = REFERENCES.get(c_type[:-1])
    if want is not None and base != want:
        return f"is {c_type}, not {base}"
    if before_length and not is_array and base in NUMBERS.values():
        return "has as many elements as the next argument says, so it is not one number"
    return None


def main() -> int:
    """Print every difference and return one when there is any."""
    declared = c_functions(Path(sys.argv[1]).read_text(encoding="utf-8"))
    bound = fortran_functions(SOURCE.read_text(encoding="utf-8"))
    problems = []
    for name, (result, arguments) in sorted(bound.items()):
        if not name.startswith("seams_"):
            continue
        if name not in declared:
            problems.append(f"{name} is not in the header")
            continue
        c_result, c_arguments = declared[name]
        want = "void" if c_result == "void" else "type(c_ptr)" if c_result.endswith("*") else "integer(c_int)"
        if result != want:
            problems.append(f"{name} returns {c_result}, not {result}")
        if len(arguments) != len(c_arguments):
            problems.append(f"{name} takes {len(c_arguments)} arguments, not {len(arguments)}")
            continue
        for place, ((c_type, c_word), (word, *rest)) in enumerate(zip(c_arguments, arguments)):
            following = c_arguments[place + 1][1] if place + 1 < len(c_arguments) else ""
            problem = argument_problem(c_type, *rest, bool(re.search(r"(^|_)(cap|len)$", following)))
            if problem:
                problems.append(f"{name}: {word} ({c_word}) {problem}")
    problems += [f"{name} has no interface" for name in sorted(set(declared) - set(bound))]
    print(f"{len(bound)} interfaces, {len(declared)} functions in the header")
    print("\n".join(problems) or "every interface agrees with the header")
    return bool(problems)


if __name__ == "__main__":
    sys.exit(main())
