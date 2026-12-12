#!/usr/bin/env python3
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

import sys
import os
from typing import Final
import javalang

USAGE = (
    "Usage: python delete-non-classes.py <path to the .java file> "
    "<output file with .java files>"
)


def delete_if_non_class(java: str, lst: str) -> None:
    try:
        with open(java, encoding='utf-8') as f:
            raw = javalang.parse.parse(f.read())
            tree = raw.filter(javalang.tree.ClassDeclaration)
            if not (tree := list((value for value in tree))):
                os.remove(java)
                with open(lst, 'a+', encoding='utf-8') as others:
                    others.write(java + "\n")
    except Exception:
        pass


if __name__ == '__main__':
    if len(sys.argv) < 3:
        print(USAGE)
        sys.exit(1)

    if len(sys.argv) == 3:
        delete_if_non_class(sys.argv[1], sys.argv[2])
    else:
        lst: Final[str] = sys.argv[1]
        for java in sys.argv[2:]:
            delete_if_non_class(java, lst)
