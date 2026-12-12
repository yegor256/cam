#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

set -e -o pipefail

home=$1
temp=$2

list=${temp}/filter-lists/unparsable-files.txt
if [ -e "${list}" ]; then
    exit
fi

mkdir -p "$(dirname "${list}")"
touch "${list}"

candidates=${temp}/files-to-parse.txt
mkdir -p "$(dirname "${candidates}")"
find "${home}" -type f -name '*.java' -print > "${candidates}"
py=${LOCAL}/filters/delete-unparsable.py
if [ -s "${candidates}" ]; then
    "${LOCAL}/help/parallel.sh" --python-batch 500 "${py}" "${list}" "${candidates}"
fi
wait

total=$(wc -l < "${candidates}" | xargs)
if [ -s "${list}" ]; then
    printf "%'d files out of %'d with an unparsable Java syntax were deleted" \
        "$(wc -l < "${list}" | xargs)" "${total}"
else
    printf "No files out of %'d had an unparsable Java syntax" \
        "${total}"
fi
