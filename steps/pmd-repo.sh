#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

# Run PMD once for all Java files of a repository and keep its violations
# per file, for metrics/pmd.sh and metrics/bug_discover.sh, so that they
# don't start a new JVM for every Java file.

set -e -o pipefail

repo=$1
pos=$2
total=$3

start=$(date +%s%N)

dir=${TARGET}/temp/pmd
report=${dir}/${repo}.csv
if [ -e "${report}" ]; then
    echo "${repo} (${pos}/${total}) was already analyzed by PMD"
    exit
fi
files=${dir}/${repo}
rm -rf "${files}"
mkdir -p "${files}"

tmp=$(mktemp -d)
cat <<EOT > "${tmp}/config.xml"
<?xml version="1.0"?>
<ruleset name="cam" xmlns="http://pmd.sourceforge.net/ruleset/2.0.0"
  xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
  xsi:schemaLocation="http://pmd.sourceforge.net/ruleset/2.0.0 https://pmd.sourceforge.io/ruleset_2_0_0.xsd">
  <description>The rules of metrics/pmd.sh and metrics/bug_discover.sh together</description>
  <rule ref="category/java/design.xml/CognitiveComplexity">
    <properties>
      <property name="reportLevel" value="1" />
    </properties>
  </rule>
  <rule ref="category/java/errorprone.xml"/>
</ruleset>
EOT

export PMD_JAVA_OPTS=${JVM_OPTS}
pmd check -R "${tmp}/config.xml" -d "${TARGET}/github/${repo}" \
    --format csv --no-progress --no-fail-on-error --no-fail-on-violation \
    --report-file "${tmp}/report.csv" 2> "${tmp}/stderr.txt" || (cat "${tmp}/stderr.txt"; exit 1)
ruby "${LOCAL}/help/pmd-split.rb" "${tmp}/report.csv" "${TARGET}/github/${repo}" "${files}"
mkdir -p "$(dirname "${report}")"
mv "${tmp}/report.csv" "${report}"
rm -rf "${tmp}"

echo "${repo} (${pos}/${total}) analyzed by PMD, $(($(wc -l < "${report}") - 1)) violations found$("${LOCAL}/help/tdiff.sh" "${start}")"
