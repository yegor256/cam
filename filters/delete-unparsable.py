#!/usr/bin/env python3
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

import sys
import os
import javalang

USAGE = (
    "Usage: python delete-unparsable.py <path to the .java file> "
    "<output file with .java files>"
)


def delete_if_unparsable(java: str, lst: str) -> None:
    """Delete the Java file when javalang cannot parse it."""
    try:
        with open(java, encoding='utf-8') as f:
            try:
                raw = javalang.parse.parse(f.read())
                tree = raw.filter(javalang.tree.ClassDeclaration)
                list((value for value in tree))
            except Exception:
                os.remove(java)
                with open(lst, 'a+', encoding='utf-8') as others:
                    others.write(java + "\n")
    except Exception:
        pass


if __name__ == '__main__':
    if len(sys.argv) < 3:
        print(USAGE)
        sys.exit(1)

    if len(sys.argv) >= 4 and sys.argv[1] == '--':
        for arg in sys.argv[3:]:
            delete_if_unparsable(arg, sys.argv[2])
    elif len(sys.argv) == 3:
        delete_if_unparsable(sys.argv[1], sys.argv[2])
    else:
        print(USAGE)
        sys.exit(1)
