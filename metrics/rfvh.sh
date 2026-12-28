#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

java=$(realpath "$1")
output=$(realpath "$2")

cd "$(dirname "${java}")"
base=$(basename "${java}")

# Inside ${TARGET}/github the history of a repository doesn't change, so the
# number for each file is computed only once and is kept in ${TARGET}/temp/rfvh/,
# to be reused by all other files of the same directory. Without this, every
# Java file would run "git log" for every file in its directory, which takes
# hours in big repositories.
memo=''
if [ -n "${TARGET}" ] && [ -d "${TARGET}/github" ]; then
    rel=$(realpath --relative-to="${TARGET}/github" "$(pwd)")
    if [[ ! "${rel}" =~ ^\.\. ]]; then
        memo=${TARGET}/temp/rfvh/${rel}
    fi
fi

# Put the number for the file into "count" or exit with 1 if it can't be calculated.
count_of() {
    local f=$1 cached
    cached=${memo}/${f}.txt
    if [ -n "${memo}" ] && [ -s "${cached}" ]; then
        read -r count < "${cached}"
    else
        if ! count=$(git log -L:"class\s:${f}" | grep -E "^[+-].*$" | grep -Ev "^\-\-\-\s\S+$" | grep -Evc "^\+\+\+\s\S+$"); then
            count='fail'
        fi
        if [ -n "${memo}" ]; then
            mkdir -p "$(dirname "${cached}")"
            echo "${count}" > "${cached}.$$"
            mv "${cached}.$$" "${cached}"
        fi
    fi
    if [ "${count}" = 'fail' ]; then
        exit 1
    fi
}

# To check that file was added in commit any time
if git status > /dev/null 2>&1 && test -n "$(git log --oneline -- "${base}")"; then
    my_rvh=$(git log -L:"class\s:${java}" | grep -E "^[+-].*$" | grep -Ev "^\-\-\-\s\S+$" | grep -Evc "^\+\+\+\s\S+$")
    files=$(git ls-tree -r "$(git branch --show-current)" --name-only | shuf)
    all_rvhs=0
    while IFS= read -r first; do
      if [ -z "${first}" ]; then
        continue
      fi
      count_of "${first}"
      all_rvhs=$((all_rvhs+count))
    done <<< "${files}"
    rfvh=$(python3 -c "print(${my_rvh} / ${all_rvhs})")
else
    rfvh=0
fi

echo "RFVH ${rfvh} Relative File Volatility by Hits for file" > "${output}"
