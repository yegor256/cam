#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

java=$(realpath "$1")
output=$(realpath "$2")

cd "$(dirname "${java}")"
base=$(basename "${java}")

# Inside ${TARGET}/github the history of a repository doesn't change, so the
# number for each file is computed only once and is kept in ${TARGET}/temp/rfvc/,
# to be reused by all other files of the same directory. Without this, every
# Java file would run "git log" for every file in its directory, which takes
# hours in big repositories.
memo=''
if [ -n "${TARGET}" ] && [ -d "${TARGET}/github" ]; then
    rel=$(realpath --relative-to="${TARGET}/github" "$(pwd)")
    if [[ ! "${rel}" =~ ^\.\. ]]; then
        memo=${TARGET}/temp/rfvc/${rel}
    fi
fi

# Put the number for the file into "count" or exit with 1 if it can't be calculated.
count_of() {
    local f=$1 cached
    cached=${memo}/${f}.txt
    if [ -n "${memo}" ] && [ -s "${cached}" ]; then
        read -r count < "${cached}"
    else
        if count=$(git log --pretty=format:"%h" "${f}" | wc -l); then
            count=$((count+1))
        else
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
    my_rvc=$(git log --pretty=format:"%h" "${java}" | wc -l)
    my_rvc=$((my_rvc+1))
    files=$(git ls-tree -r "$(git branch --show-current)" --name-only | shuf)
    all_rvcs=0
    while IFS= read -r first; do
      if [ -z "${first}" ]; then
        continue
      fi
      count_of "${first}"
      all_rvcs=$((all_rvcs+count))
    done <<< "${files}"
    rfvc=$(python3 -c "print(${my_rvc} / ${all_rvcs})")
else
    rfvc=0
fi

echo "RFVC ${rfvc} Relative File Volatility by Commits for file" > "${output}"
