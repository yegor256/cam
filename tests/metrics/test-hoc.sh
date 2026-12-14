#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

temp=$1
stdout=$2

{
    hoc_script_path="${LOCAL}/metrics/hoc.sh"
    cd "${temp}"

    rm -rf ./*
    rm -rf .git

    git init --quiet .
    git config user.email 'foo@example.com'
    git config user.name 'Foo'
    git config commit.gpgsign false

    java_dir="./foo/dir/"
    java="FooTest.java"

    mkdir -p "${java_dir}"
    cd ${java_dir}

    touch "${java}"
    touch "stdout"

    printf "class Foo {}" > "${java}"
    git add "${java}"
    git commit --no-verify --quiet -m "first commit"
    ${hoc_script_path} "${java}" "stdout"
    grep "HoC 1" "stdout"

    printf "class Foo {\n\tint x;\n\tbool y;\n}\n" > "${java}"
    git add "${java}"
    git commit --no-verify --quiet -m "+second commit"
    ${hoc_script_path} "${java}" "stdout"
    grep "HoC 6" "stdout"

    printf "class Foo {\n\tbool z;\n}\n" > "${java}"
    git add "${java}"
    git commit --no-verify --quiet -m "-third commit"
    ${hoc_script_path} "${java}" "stdout"
    grep "HoC 9" "stdout"
} > "${stdout}" 2>&1
echo "👍🏻 Correctly calculated hits of code"

{
    cd "${temp}"
    rm -rf ./*
    rel_repo="./gh/repo"
    mkdir -p "${rel_repo}"
    cd "${rel_repo}"
    git init --quiet .
    git config user.email 'foo@example.com'
    git config user.name 'Foo'
    git config commit.gpgsign false
    java="FooTest.java"
    printf "class Foo {}" > "${java}"
    git add "${java}"
    git commit --no-verify --quiet -m "first commit"
    cd "${temp}"
    hoc_out="${temp}/hoc-relative.txt"
    touch "${hoc_out}"
    "${LOCAL}/metrics/hoc.sh" "${rel_repo}/${java}" "${hoc_out}"
    grep "HoC 1" "${hoc_out}"
} > "${stdout}" 2>&1
echo "👍🏻 HoC works with a relative file path from another working directory"
