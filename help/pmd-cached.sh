#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

# Print PMD violations of a Java file, as found earlier by steps/pmd-repo.sh
# for the entire repository: one violation per line, the rule name, a TAB,
# and the description. Exits with 1 if the repository hasn't been analyzed,
# so that the caller has to run PMD for this file alone.

set -e -o pipefail

java=$1

if [ -z "${TARGET}" ]; then
    exit 1
fi
rel=$(realpath --relative-to="${TARGET}/github" "${java}")
if [[ "${rel}" =~ ^\.\. ]] || [[ ! "${rel}" =~ ^[^/]+/[^/]+/ ]]; then
    exit 1
fi
repo=$(echo "${rel}" | cut -d/ -f1-2)
if [ ! -e "${TARGET}/temp/pmd/${repo}.csv" ]; then
    exit 1
fi
txt=${TARGET}/temp/pmd/${repo}/${rel#"${repo}/"}.txt
if [ -e "${txt}" ]; then
    cat "${txt}"
fi
