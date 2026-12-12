#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

temp=$1
stdout=$2

{
    javaTemp="${temp}/Foo1.java.temp"
    echo "interface Foo {}" > "${javaTemp}"
    java="${temp}/Foo1.java"
    echo "" > "${java}"
    iconv -f ASCII -t UTF-16 "${javaTemp}" > "${java}"
    "${LOCAL}/filters/delete-wrong-encoding.py" "${java}" "${temp}/deleted.txt"
    test ! -e "${java}"
    grep "${java}" "${temp}/deleted.txt"
} > "${stdout}" 2>&1
echo "👍🏻 A Java file with a UTF-16 encoding deleted correctly"

{
    javaTemp="${temp}/Foo2.java.temp"
    echo "interface Foo {}" > "${javaTemp}"
    java="${temp}/Foo2.java"
    echo "" > "${java}"
    iconv -f ASCII -t UTF-32 "${javaTemp}" > "${java}"
    "${LOCAL}/filters/delete-wrong-encoding.py" "${java}" "${temp}/deleted.txt"
    test ! -e "${java}"
    grep "${java}" "${temp}/deleted.txt"
} > "${stdout}" 2>&1
echo "👍🏻 A Java file with a UTF-32 encoding deleted correctly"

{
    java="${temp}/Foo3.java"
    echo "interface Foo {}" > "${java}"
    "${LOCAL}/filters/delete-wrong-encoding.py" "${java}" "${temp}/deleted.txt"
    test -e "${java}"
    grep -v "${java}" "${temp}/deleted.txt"
} > "${stdout}" 2>&1
echo "👍🏻 A Java file with a UTF-8 encoding was not deleted"

{
    list=${temp}/batch-deleted.txt
    : > "${list}"
    ok_java=${temp}/BatchOk.java
    echo "class BatchOk {}" > "${ok_java}"
    bad_temp=${temp}/BatchBad.java.temp
    echo "interface Foo {}" > "${bad_temp}"
    bad_java=${temp}/BatchBad.java
    iconv -f ASCII -t UTF-16 "${bad_temp}" > "${bad_java}"
    python3 "${LOCAL}/filters/delete-wrong-encoding.py" -- "${list}" "${ok_java}" "${bad_java}"
    test -e "${ok_java}"
    test ! -e "${bad_java}"
    grep "${bad_java}" "${list}"
} > "${stdout}" 2>&1
echo "👍🏻 A batched invocation deletes only bad encodings"

{
    list=${temp}/batch-one.txt
    : > "${list}"
    one_temp=${temp}/BatchOne.java.temp
    echo "interface Foo {}" > "${one_temp}"
    one_java=${temp}/BatchOne.java
    iconv -f ASCII -t UTF-16 "${one_temp}" > "${one_java}"
    python3 "${LOCAL}/filters/delete-wrong-encoding.py" -- "${list}" "${one_java}"
    test -e "${list}"
    test ! -e "${one_java}"
    grep "${one_java}" "${list}"
} > "${stdout}" 2>&1
echo "👍🏻 A one-file batch deletes a bad encoding"

{
    if ! "${LOCAL}/filters/delete-wrong-encoding.py" > "${temp}/message"; then
        grep "Usage: python delete-wrong-encoding.py <path to the .java file> <output file with .java files>" "${temp}/message"
    fi
    if ! "${LOCAL}/filters/delete-wrong-encoding.py" "${java}" > "${temp}/message"; then
        grep "Usage: python delete-wrong-encoding.py <path to the .java file> <output file with .java files>" "${temp}/message"
    fi
} > "${stdout}" 2>&1
echo "👍🏻 Usage works correctly"
