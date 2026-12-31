#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

stdout=$2

csv=${TARGET}/foo.csv
tex=${TARGET}/foo.tex

{
    rm -f "${csv}"
    msg=$("${LOCAL}/steps/discover-repos.rb" --dry --pause=0 --total=3 --page-size=1 --min-stars=100 --max-stars=1000 "--csv=${csv}"  "--tex=${tex}")
    echo "${msg}"
    echo "${msg}" | grep "Completed querying for year $(date +%Y). Found 3 repositories so far."
    echo "${msg}" | grep "Found 3 total repositories in GitHub"
    test -e "${csv}"
    test -s "${tex}"
    test "$(wc -l < "${csv}" | xargs)" = '4'
    test "$(head -1 "${csv}" | tr "," "\n" | wc -l | xargs)" = '9'
    python3 -c 'import csv, sys; rows = list(csv.reader(open(sys.argv[1], newline=""))); assert all(len(r) == 9 for r in rows), rows; assert rows[1][4] == "\"Quoted\" name, with commas and a newline", rows[1][4]' "${csv}"
} > "${stdout}" 2>&1
echo "👍🏻 Small repositories discovery test is succeed"

{
    rm -f "${csv}" "${tex}"
    "${LOCAL}/steps/discover-repos.rb" --dry --total=0 "--csv=${csv}" "--tex=${tex}"
    test -s "${tex}"
    test "$(wc -l < "${csv}" | xargs)" = '1'
    grep -Fx 'full_name,default_branch,created_at,open_issues_count,description,topics,stars,forks,size' "${csv}"
} > "${stdout}" 2>&1
echo "👍🏻 Empty repository discovery test passed"

{
    rm -f "${csv}"
    msg=$("${LOCAL}/steps/discover-repos.rb" --dry --pause=0 --total=35 --page-size=30 --min-stars=100 --max-stars=1000 "--csv=${csv}"  "--tex=${tex}")
    echo "${msg}"
    echo "${msg}" | grep "Found 60 total repositories in GitHub"
    echo "${msg}" | grep "We will use only the first 35 repositories"
    test -e "${csv}"
    test -s "${tex}"
    test "$(wc -l < "${csv}" | xargs)" = '36'
    test "$(head -1 "${csv}" | tr "," "\n" | wc -l | xargs)" = '9'
} > "${stdout}" 2>&1
echo "👍🏻 Medium repositories discovery test is succeed"

{
    msg=$("${LOCAL}/steps/discover-repos.rb" --dry --pause=0 --total=1 --page-size=1 --start-year=2025 --min-stars=400 --max-stars=10000 "--csv=${csv}" "--tex=${tex}")
    echo "${msg}"
    python3 - "${tex}" <<'PY'
from pathlib import Path
import sys
block = Path(sys.argv[1]).read_text().split(r'\begin{ffcode}')[1].split(r'\end{ffcode}')[0].strip()
assert block == '\n'.join([
    'stars:400..10000', 'size:>=100', 'language:java', 'created:2025-01-01..2025-12-31',
    'is:public', 'mirror:false', 'archived:false', 'template:false', 'NOT', 'android'
]), block
PY
} > "${stdout}" 2>&1
echo "👍🏻 Report records every search criterion"

{
    queries=${TARGET}/queries.txt
    rm -f "${queries}"
    msg=$(CAM_QUERY_LOG="${queries}" RUBYOPT="-r${LOCAL}/tests/steps/discover_repos_search.rb" "${LOCAL}/steps/discover-repos.rb" --pause=0 --total=2 --page-size=1 --start-year=2025 "--csv=${csv}" "--tex=${tex}")
    echo "${msg}"
    python3 - "${tex}" "${queries}" <<'PY'
from pathlib import Path
import sys
queries = Path(sys.argv[2]).read_text().splitlines()
assert len(queries) == 3 and queries[0] == queries[1] and queries[0] != queries[2], queries
assert 'created:2025-01-01..2025-12-31' in queries[0], queries
assert 'created:2024-01-01..2024-12-31' in queries[2], queries
block = Path(sys.argv[1]).read_text().split(r'\begin{ffcode}')[1].split(r'\end{ffcode}')[0].strip()
assert block == '\n\n'.join(query.replace(' ', '\n') for query in dict.fromkeys(queries)), block
PY
    test "$(wc -l < "${csv}" | xargs)" = '3'
} > "${stdout}" 2>&1
echo "👍🏻 Report records each queried year once, in search order"
