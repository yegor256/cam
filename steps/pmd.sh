#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

# Run PMD once per repository, see steps/pmd-repo.sh. If it fails or
# times out for a repository, the metrics will run PMD file by file.

set -e -o pipefail

start=$(date +%s%N)

jobs=${TARGET}/temp/jobs/pmd-jobs.txt
rm -rf "${jobs}"
mkdir -p "$(dirname "${jobs}")"
touch "${jobs}"

repos=$(find "${TARGET}/github" -maxdepth 2 -mindepth 2 -type d -print)
total=$(echo "${repos}" | wc -l | xargs)

declare -i repo=0
sh="$(dirname "$0")/pmd-repo.sh"
echo "${repos}" | while IFS= read -r d; do
    if [ -z "${d}" ]; then
        continue
    fi
    r=$(realpath --relative-to="${TARGET}/github" "${d}")
    repo=$((repo+1))
    printf "timeout 1h %s %s %s %s || true\n" "${sh@Q}" "${r@Q}" "${repo@Q}" "${total@Q}" >> "${jobs}"
done

"${LOCAL}/help/parallel.sh" "${jobs}"
wait

done=$(find "${TARGET}/temp/pmd" -maxdepth 2 -mindepth 2 -type f -name '*.csv' 2>/dev/null | wc -l | xargs)

echo "All ${total} repositories passed through PMD, ${done} of them have reports, in $(nproc) threads$("${LOCAL}/help/tdiff.sh" "${start}")"
