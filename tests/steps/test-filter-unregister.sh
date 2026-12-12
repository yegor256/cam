#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

stdout=$2

{
    python3 -c "
from pathlib import Path
lines = Path('${LOCAL}/Makefile').read_text().splitlines()
start = next(i for i, line in enumerate(lines) if line.startswith('filter:'))
recipe = []
for line in lines[start + 1:]:
    if not line.strip() or line.lstrip().startswith('#'):
        continue
    if not line.startswith('\t'):
        break
    if 'step,filter' in line:
        recipe.append('filter')
    if 'step,unregister' in line:
        recipe.append('unregister')
assert recipe == ['filter', 'unregister'], recipe
"

    echo -e 'repo,branch\nfiltered/away,master\nkept/here,master\n' > "${TARGET}/repositories.csv"
    rm -rf "${TARGET}/github"
    mkdir -p "${TARGET}/github/kept/here"
    "${LOCAL}/steps/unregister.sh" > "${TARGET}/temp/unregister.log"
    grep "filtered/away" "${TARGET}/repositories.csv" && exit 1
    grep "kept/here" "${TARGET}/repositories.csv"
    grep "The clone of filtered/away is absent, unregistered" "${TARGET}/temp/unregister.log"
} > "${stdout}" 2>&1
echo "👍🏻 filter-unregister resume contract holds"