#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

repo=$1
pos=$2
total=$3
metrics=$4

start=$(date +%s%N)

dir=${TARGET}/measurements/${repo}
ddir=${TARGET}/data/${repo}
if [ -e "${ddir}" ]; then
    declare -i found=0
    declare -i missing=0
    for m in ${metrics}; do
        if [ -e "${ddir}/${m}.csv" ]; then
            found=$((found+1))
        else
            missing=$((missing+1))
        fi
    done
    if [ "${missing}" = 0 ]; then
        echo "All ${found} metrics in ${repo} already aggregated (${pos}/${total}): ${ddir}"
        exit
    fi
    echo "Not all $((found+missing)) metrics aggregated in ${repo} (${pos}/${total}), ${missing} missing: ${ddir}"
fi

if [ ! -e "${dir}" ]; then
    echo "Nothing to aggregate in ${repo} (${pos}/${total}), no measurements in ${ddir}"
    exit
fi

stats=$("${LOCAL}/help/aggregate-repo.rb" "${dir}" "${ddir}" "${metrics}")
read -r files sum <<< "${stats}"

echo "${repo} (${pos}/${total}) aggregated (.m files=${files}, sum=${sum})$("${LOCAL}/help/tdiff.sh" "${start}")"
