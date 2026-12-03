#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

stdout=$2
file_name="file -p (test ) \n\?.k"
repo_name="comp_.lex\$repo[info]>"

{
    echo "${TARGET}"
    rm -rf "${TARGET}/data"
    rm -rf "${TARGET}/measurements"
    rm -rf "${TARGET}/summary"
    rm -rf "${TARGET}/temp"
    dir1="${TARGET}/measurements/${repo_name}1"
    mkdir -p "${dir1}"
    "${LOCAL}/steps/summarize.sh"
    test -z "$(ls -A "${TARGET}/data/summary")"
} > "${stdout}" 2>&1
echo "👍🏻 Summarization step handled empty repository correctly"

{
    rm -rf "${TARGET}/data"
    rm -rf "${TARGET}/measurements"
    rm -rf "${TARGET}/summary"
    rm -rf "${TARGET}/temp"
    dir1="${TARGET}/measurements/${repo_name}1"
    mkdir -p "${TARGET}/temp"
    touch "${TARGET}/temp/repos-to-aggregate.txt"
    echo "${repo_name}1" >> "${TARGET}/temp/repos-to-aggregate.txt"
    mkdir -p "${dir1}"
    echo "50" > "${dir1}/${file_name}1.m.LOC"
    echo "100" > "${dir1}/${file_name}2.m.LOC"
    echo "10" > "${dir1}/${file_name}1.m.CYC"
    echo "20" > "${dir1}/${file_name}2.m.CYC"
    "${LOCAL}/steps/summarize.sh"
    test -e "${TARGET}/data/summary/LOC.csv"
    test -e "${TARGET}/data/summary/CYC.csv"
    grep -F "${repo_name}1,2,150" < "${TARGET}/data/summary/LOC.csv"
    grep -F "${repo_name}1,2,30" < "${TARGET}/data/summary/CYC.csv"
} > "${stdout}" 2>&1
echo "👍🏻 Summarization step handled multiple metrics correctly"

{
    rm -rf "${TARGET}/data"
    rm -rf "${TARGET}/measurements"
    rm -rf "${TARGET}/summary"
    rm -rf "${TARGET}/temp"
    dir1="${TARGET}/measurements/${repo_name}1"
    mkdir -p "${TARGET}/temp"
    touch "${TARGET}/temp/repos-to-aggregate.txt"
    echo "${repo_name}1" >> "${TARGET}/temp/repos-to-aggregate.txt"
    echo "${repo_name}2" >> "${TARGET}/temp/repos-to-aggregate.txt"
    mkdir -p "${dir1}"
    echo "50" > "${dir1}/${file_name}1.m.LOC"
    echo "100" > "${dir1}/${file_name}2.m.LOC"
    echo "10" > "${dir1}/${file_name}1.m.CYC"
    dir2="${TARGET}/measurements/${repo_name}2"
    mkdir -p "${dir2}"
    echo "25" > "${dir2}/${file_name}1.m.LOC"
    "${LOCAL}/steps/summarize.sh"
    test -e "${TARGET}/data/summary/LOC.csv"
    grep -F "${repo_name}1,2,150" < "${TARGET}/data/summary/LOC.csv"
    grep -F "${repo_name}2,1,25" < "${TARGET}/data/summary/LOC.csv"
    test -e "${TARGET}/data/summary/CYC.csv"
    grep -F "${repo_name}1,1,10" < "${TARGET}/data/summary/CYC.csv"
    if grep "${repo_name}2" < "${TARGET}/data/summary/CYC.csv"; then
        exit 1
    fi
} > "${stdout}" 2>&1
echo "👍🏻 Summarization step handled mixed metrics across repositories correctly"

{
    rm -rf "${TARGET}/data" "${TARGET}/measurements" "${TARGET}/temp"
    mkdir -p "${TARGET}/temp"
    echo "x/y" > "${TARGET}/temp/repos-to-aggregate.txt"
    dir="${TARGET}/measurements/x/y/src"
    mkdir -p "${dir}"
    echo "1" > "${dir}/A.java.m.NHD"
    echo "0.75" > "${dir}/B.java.m.NHD"
    echo "0" > "${dir}/C.java.m.NHD"
    echo "7" > "${dir}/A.java.m.LOC"
    echo "1" > "${dir}/B.java.m.LOC"
    echo "1" > "${dir}/C.java.m.LOC"
    echo "1" > "${dir}/D.java.m.LOC"
    echo "1.5" > "${dir}/A.java.m.RAF"
    "${LOCAL}/steps/summarize.sh"
    grep -Fx "x/y,2,1,.50,.50,0,1" < "${TARGET}/data/summary/NHD.csv"
    grep -Fx "x/y,4,10,2.50,1.00,1,7" < "${TARGET}/data/summary/LOC.csv"
    grep -Fx "x/y,0,0,0,0,999999,0" < "${TARGET}/data/summary/RAF.csv"
} > "${stdout}" 2>&1
echo "👍🏻 Summarization step formatted numbers correctly"

{
    rm -rf "${TARGET}/data" "${TARGET}/measurements" "${TARGET}/temp"
    mkdir -p "${TARGET}/temp"
    for r in $(seq 1 10); do
        echo "big/r${r}" >> "${TARGET}/temp/repos-to-aggregate.txt"
        dir="${TARGET}/measurements/big/r${r}"
        mkdir -p "${dir}"
        for i in $(seq 1 30); do
            for a in $(seq 1 20); do
                echo "${i}" > "${dir}/F${i}.java.m.M${a}"
            done
        done
    done
    timeout 30 "${LOCAL}/steps/summarize.sh"
    grep -Fx "big/r3,30,465,15.50,15.50,1,30" < "${TARGET}/data/summary/M7.csv"
} > "${stdout}" 2>&1
echo "👍🏻 Summarization step processed many metrics quickly"

{
    rm -rf "${TARGET}/data" "${TARGET}/measurements" "${TARGET}/temp"
    mkdir -p "${TARGET}/temp"
    echo "a/b" > "${TARGET}/temp/repos-to-aggregate.txt"
    dir="${TARGET}/measurements/a/b/Foo.java"$'\n'"bar"
    mkdir -p "${dir}"
    echo "5" > "${dir}/Foo.java.m.LOC"
    "${LOCAL}/steps/summarize.sh"
    grep -Fx "a/b,1,5,5.00,5,5,5" < "${TARGET}/data/summary/LOC.csv"
} > "${stdout}" 2>&1
echo "👍🏻 Summarization step handled a newline in a directory name"
