#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

stdout=$2

{
    repo="foo/bar test, ; "
    dir="${TARGET}/measurements/${repo}/a, ; -"
    mkdir -p "${dir}"
    m="Foo,- ;Bar.java.m"
    touch "${dir}/${m}"
    echo ".75" > "${dir}/${m}.nhd"
    echo "42" > "${dir}/${m}.loc"
    msg=$("${LOCAL}/steps/aggregate-repo.sh" "${repo}" 1 1 'loc nhd')
    test "$(echo "${msg}" | grep -c "sum=0")" == 0
    test "$(echo "${msg}" | grep -c "files=0")" == 0
    test -e "${TARGET}/data/${repo}/all.csv"
    grep "/a\\\\, ; -/Foo\\\\,- ;Bar.java,42.000,0.750" "${TARGET}/data/${repo}/all.csv"
    grep "java_file,loc,nhd" "${TARGET}/data/${repo}/all.csv"
    test -e "${TARGET}/data/${repo}/loc.csv"
    grep "java_file,loc" "${TARGET}/data/${repo}/loc.csv"
    grep "/a\\\\, ; -/Foo\\\\,- ;Bar.java,42" "${TARGET}/data/${repo}/loc.csv"
    test -e "${TARGET}/data/${repo}/nhd.csv"
    grep ",42" "${TARGET}/data/${repo}/loc.csv"
} > "${stdout}" 2>&1
echo "👍🏻 A repo aggregated correctly"

{
    repo="dog/cat"
    dir="${TARGET}/data/${repo}"
    mkdir -p "${dir}"
    touch "${dir}/loc.csv"
    msg=$("${LOCAL}/steps/aggregate-repo.sh" "${repo}" 1 1 'loc nhd')
    echo "${msg}" | grep "Not all 2 metrics aggregated"
} > "${stdout}" 2>&1
echo "👍🏻 A partially aggregated repo processed correctly"

{
    repo="big/one"
    dir="${TARGET}/measurements/${repo}/src"
    mkdir -p "${dir}"
    for i in $(seq 1 300); do
        touch "${dir}/F${i}.java.m"
        for a in $(seq 1 30); do
            echo "${i}.${a}" > "${dir}/F${i}.java.m.M${a}"
        done
    done
    timeout 30 "${LOCAL}/steps/aggregate-repo.sh" "${repo}" 1 1 "$(seq -f 'M%g' 1 30 | xargs)"
    test "$(wc -l < "${TARGET}/data/${repo}/all.csv")" -eq 301
} > "${stdout}" 2>&1
echo "👍🏻 A big repo aggregated quickly"

{
    repo="odd/values"
    dir="${TARGET}/measurements/${repo}"
    mkdir -p "${dir}"
    touch "${dir}/Foo.java.m"
    echo "NaN" > "${dir}/Foo.java.m.a"
    echo "7.648300547618319e-05" > "${dir}/Foo.java.m.b"
    echo "-1.2345" > "${dir}/Foo.java.m.c"
    echo "" > "${dir}/Foo.java.m.d"
    msg=$("${LOCAL}/steps/aggregate-repo.sh" "${repo}" 1 1 'a b c d e')
    echo "${msg}" | grep "files=1, sum=-1.234)"
    grep "^/Foo.java,NaN,0.000,-1.234,0.000,-$" "${TARGET}/data/${repo}/all.csv"
    grep "^/Foo.java,7.648300547618319e-05$" "${TARGET}/data/${repo}/b.csv"
} > "${stdout}" 2>&1
echo "👍🏻 Odd values aggregated correctly"

{
    repo="broken/value"
    dir="${TARGET}/measurements/${repo}"
    mkdir -p "${dir}"
    touch "${dir}/Foo.java.m"
    echo "oops" > "${dir}/Foo.java.m.a"
    if "${LOCAL}/steps/aggregate-repo.sh" "${repo}" 1 1 'a'; then
        echo "A broken value didn't stop the aggregation"
        exit 1
    fi
} > "${stdout}" 2>&1
echo "👍🏻 A broken value stopped the aggregation"
