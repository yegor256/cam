#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

set -e -o pipefail

home=$1
temp=$2

list=${temp}/filter-lists/wrong-encoding.txt
if [ -e "${list}" ]; then
    exit
fi

mkdir -p "$(dirname "${list}")"
touch "${list}"

candidates=${temp}/classes-to-filter.txt
mkdir -p "$(dirname "${candidates}")"
find "${home}" -type f -name '*.java' -print > "${candidates}"
py=${LOCAL}/filters/delete-wrong-encoding.py
if [ -s "${candidates}" ]; then
    "${LOCAL}/help/parallel.sh" --python-batch 500 "${py}" "${list}" "${candidates}"
fi
wait

total=$(wc -l < "${candidates}" | xargs)
if [ -s "${list}" ]; then
    printf "%'d files out of %'d with wrong encoding were deleted" \
        "$(wc -l < "${list}")" "${total}"
else
    if [ "${total}" -eq 0 ]; then
        printf "There were no Java classes with wrong encoding, nothing to delete"
    else
        printf "All %'d files are with correct encoding (utf-8/ascii), nothing to delete" \
            "${total}"
    fi
fi
