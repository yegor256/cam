#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

stdout=$2

{
    echo -e 'repo,branch\nfoo/bar,master,44,99\nboom/boom,master\n' > "${TARGET}/repositories.csv"
    rm -rf "${TARGET}/github"
    mkdir -p "${TARGET}/github/boom/boom"
    msg=$("${LOCAL}/steps/unregister.sh")
    echo "${msg}"
    cat "${TARGET}/temp/repositories-before-unregister.txt"
    cat "${TARGET}/repositories.csv"
    grep "boom/boom" "${TARGET}/repositories.csv"
    echo "${msg}" | grep "All 2 repositories checked"
    echo "${msg}" | grep "The clone of foo/bar is absent, unregistered"
    test "$(wc -l < "${TARGET}/repositories.csv" | xargs)" = '2'
} > "${stdout}" 2>&1
echo "👍🏻 A broken repo clone was unregistered"

{
    filter_line=$(grep -n '^filter:' "${LOCAL}/Makefile" | cut -d: -f1 | head -1)
    ordered=$(tail -n +"$((filter_line + 1))" "${LOCAL}/Makefile" | awk '
    /^[^\t#]/ && /:/ { exit }
    /step,filter/ { print "filter" }
    /step,unregister/ { print "unregister" }
  ')
    test "$(echo "${ordered}" | xargs)" = "filter unregister"

    echo -e 'repo,branch\nfiltered/away,master\nkept/here,master\n' > "${TARGET}/repositories.csv"
    rm -rf "${TARGET}/github"
    mkdir -p "${TARGET}/github/kept/here" "${TARGET}/temp"
    "${LOCAL}/steps/unregister.sh" > "${TARGET}/temp/unregister.log"
    grep "filtered/away" "${TARGET}/repositories.csv" && exit 1
    grep "kept/here" "${TARGET}/repositories.csv"
    grep "The clone of filtered/away is absent, unregistered" "${TARGET}/temp/unregister.log"
} > "${stdout}" 2>&1
echo "👍🏻 Make filter target unregisters repos removed by filters"
