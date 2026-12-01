#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

stdout=$2

repo=${TARGET}/github/foo/bar

{
    rm -rf "${repo}" "${TARGET}/temp/rfvc" "${TARGET}/temp/rfvh"
    mkdir -p "${repo}/src"
    cd "${repo}"
    git init --quiet .
    git config user.email 'foo@example.com'
    git config user.name 'Foo'
    git config commit.gpgsign false
    for i in 1 2 3; do
        printf "class Foo%s {\n}\n" "${i}" > "src/Foo${i}.java"
        git add .
        git commit --no-verify --quiet -m "commit ${i}"
    done
    printf "class Foo1 {\n  int x;\n}\n" > "src/Foo1.java"
    git commit --no-verify --quiet -am "change"
    for m in rfvc rfvh; do
        "${LOCAL}/metrics/${m}.sh" "${repo}/src/Foo1.java" "${TARGET}/memo.txt"
        test -s "${TARGET}/temp/${m}/foo/bar/src/Foo2.java.txt"
        "${LOCAL}/metrics/${m}.sh" "${repo}/src/Foo1.java" "${TARGET}/memo-again.txt"
        direct=${TARGET}/direct.txt
        env TARGET= "${LOCAL}/metrics/${m}.sh" "${repo}/src/Foo1.java" "${direct}"
        cat "${TARGET}/memo.txt"
        diff "${TARGET}/memo.txt" "${TARGET}/direct.txt"
        diff "${TARGET}/memo-again.txt" "${TARGET}/direct.txt"
    done
} > "${stdout}" 2>&1
echo "👍🏻 RFVC and RFVH give the same numbers with and without the memo"
