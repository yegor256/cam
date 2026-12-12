#!/usr/bin/env python3
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

import sys
import os
from typing import Final
import chardet

USAGE = (
    "Usage: python delete-wrong-encoding.py <path to the .java file> "
    "<output file with .java files>"
)


def delete_if_wrong_encoding(java: str, lst: str) -> None:
    try:
        with open(java, 'rb') as f:
            rawdata = f.read()
            result = chardet.detect(rawdata)
            encoding = result['encoding']
            confidence = result['confidence']

        if not (encoding in ('ascii', 'UTF-8') and 1.0 - confidence < 0.01):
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
        delete_if_wrong_encoding(sys.argv[1], sys.argv[2])
    else:
        lst: Final[str] = sys.argv[1]
        for java in sys.argv[2:]:
            delete_if_wrong_encoding(java, lst)
