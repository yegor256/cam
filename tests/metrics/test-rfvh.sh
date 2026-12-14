#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

temp=$1
stdout=$2

{
    metric_script_path="${LOCAL}/metrics/rfvh.sh"
    cd "${temp}"

    rm -rf ./*
    rm -rf .git

    git init --quiet .
    git config user.email 'foo@example.com'
    git config user.name 'Foo'
    git config commit.gpgsign false

    java_dir="./foo/dir/"
    java1="FooTest.java"
    java2="FooTest2.java"
    java3="FooTest3.java"

    mkdir -p "${java_dir}"
    cd ${java_dir}

    touch "${java1}"
    touch "stdout"

    printf "class Foo {}" > "${java1}"
    git add "${java1}"
    git commit --no-verify --quiet -m "first commit"
    ${metric_script_path} "${java1}" "stdout"
    grep "RFVH 1" "stdout"

    printf "class Foo {}" > "${java2}"
    git add "${java2}"
    git commit --no-verify --quiet -m "+second commit"
    ${metric_script_path} "${java1}" "stdout"
    grep "RFVH 0.5" "stdout"

    printf "class Foo {}" > "${java3}"
    git add "${java3}"
    git commit --no-verify --quiet -m "-third commit"
    ${metric_script_path} "${java1}" "stdout"
    grep "RFVH 0.33" "stdout"
} > "${stdout}" 2>&1
echo "👍🏻 Correctly calculated relative file volatility by hits"

{
    repo=${TARGET}/github/foo/bar
    rm -rf "${repo}" "${TARGET}/temp/rfvh"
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
    "${LOCAL}/metrics/rfvh.sh" "${repo}/src/Foo1.java" "${TARGET}/memo.txt"
    test -s "${TARGET}/temp/rfvh/foo/bar/src/Foo2.java.txt"
    "${LOCAL}/metrics/rfvh.sh" "${repo}/src/Foo1.java" "${TARGET}/memo-again.txt"
    direct=${TARGET}/direct.txt
    env TARGET= "${LOCAL}/metrics/rfvh.sh" "${repo}/src/Foo1.java" "${direct}"
    cat "${direct}"
    grep "^RFVH " "${direct}"
    diff "${TARGET}/memo.txt" "${direct}"
    diff "${TARGET}/memo-again.txt" "${direct}"
} > "${stdout}" 2>&1
echo "👍🏻 RFVH is the same with and without the memo in \${TARGET}/temp/rfvh"

{
    cd "${temp}"
    rm -rf ./*
    rel_target="./dataset"
    rel_repo="${rel_target}/github/foo/bar"
    mkdir -p "${rel_repo}/src"
    cd "${rel_repo}"
    git init --quiet .
    git config user.email 'foo@example.com'
    git config user.name 'Foo'
    git config commit.gpgsign false
    for i in 1 2 3; do
        printf "class Foo%s {\n}\n" "${i}" > "src/Foo${i}.java"
        git add .
        git commit --no-verify --quiet -m "commit ${i}"
    done
    cd "${temp}"
    rfvh_out="${temp}/rfvh-relative.txt"
    touch "${rfvh_out}"
    env TARGET="${rel_target}" "${LOCAL}/metrics/rfvh.sh" "${rel_repo}/src/Foo1.java" "${rfvh_out}"
    grep "^RFVH " "${rfvh_out}"
} > "${stdout}" 2>&1
echo "👍🏻 RFVH works with a relative file path from another working directory"
