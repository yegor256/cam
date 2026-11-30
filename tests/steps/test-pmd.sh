#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

stdout=$2

java="${TARGET}/github/foo/bar/src/Foo long 'weird' name (--).java"
other=${TARGET}/github/foo/bar/src/Clean.java

{
    rm -rf "${TARGET}/github" "${TARGET}/temp/pmd"
    mkdir -p "$(dirname "${java}")"
    cat > "${java}" <<'JAVA'
class Foo {
    static int x;
    int simple(int value) {
        if (value > 0) {
            return value;
        }
        return 0;
    }
    int nested(int value) {
        if (value > 0) {
            if (value > 1) {
                return value;
            }
        }
        return 0;
    }
}
JAVA
    echo "class Clean {}" > "${other}"
    msg=$("${LOCAL}/steps/pmd.sh")
    echo "${msg}"
    echo "${msg}" | grep "foo/bar (1/1) analyzed by PMD"
    echo "${msg}" | grep "1 of them have reports"
    test -s "${TARGET}/temp/pmd/foo/bar.csv"
    "${LOCAL}/help/pmd-cached.sh" "${java}" | grep -E "^CognitiveComplexity"$'\t'".*complexity of 3"
    test -z "$("${LOCAL}/help/pmd-cached.sh" "${other}")"
} > "${stdout}" 2>&1
echo "👍🏻 PMD analyzed the entire repository at once"

{
    for f in "${java}" "${other}"; do
        "${LOCAL}/metrics/pmd.sh" "${f}" "${TARGET}/cached.m"
        "${LOCAL}/metrics/bug_discover.sh" "${f}" "${TARGET}/cached.m.bugs"
        mv "${TARGET}/temp/pmd" "${TARGET}/temp/pmd-off"
        if "${LOCAL}/help/pmd-cached.sh" "${f}"; then
            exit 1
        fi
        "${LOCAL}/metrics/pmd.sh" "${f}" "${TARGET}/direct.m"
        "${LOCAL}/metrics/bug_discover.sh" "${f}" "${TARGET}/direct.m.bugs"
        mv "${TARGET}/temp/pmd-off" "${TARGET}/temp/pmd"
        diff "${TARGET}/cached.m" "${TARGET}/direct.m"
        diff "${TARGET}/cached.m.bugs" "${TARGET}/direct.m.bugs"
    done
    "${LOCAL}/metrics/pmd.sh" "${java}" "${TARGET}/cached.m"
    grep "^CoCo 4 " "${TARGET}/cached.m"
    grep "^CoCoMx 3 " "${TARGET}/cached.m"
    "${LOCAL}/metrics/bug_discover.sh" "${java}" "${TARGET}/cached.m.bugs"
    grep -E "^BugNum [1-9]" "${TARGET}/cached.m.bugs"
} > "${stdout}" 2>&1
echo "👍🏻 Cached PMD results are the same as the results of PMD for one file"

{
    msg=$("${LOCAL}/steps/pmd.sh")
    echo "${msg}" | grep "foo/bar (1/1) was already analyzed by PMD"
} > "${stdout}" 2>&1
echo "👍🏻 PMD doesn't analyze a repository twice"
