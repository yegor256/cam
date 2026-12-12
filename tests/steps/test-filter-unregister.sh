#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

stdout=$2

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
    mkdir -p "${TARGET}/github/kept/here"
    "${LOCAL}/steps/unregister.sh" > "${TARGET}/temp/unregister.log"
    grep "filtered/away" "${TARGET}/repositories.csv" && exit 1
    grep "kept/here" "${TARGET}/repositories.csv"
    grep "The clone of filtered/away is absent, unregistered" "${TARGET}/temp/unregister.log"
} > "${stdout}" 2>&1
echo "👍🏻 filter-unregister resume contract holds"