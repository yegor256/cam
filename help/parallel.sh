#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

parallel_prepare() {
  # Raise the open-file soft limit to the hard limit so that GNU parallel
  # does not print "Only enough file handles to run N jobs in parallel".
  hard=$(ulimit -Hn 2>/dev/null || echo "")
  if [ -n "${hard}" ]; then
    ulimit -Sn "${hard}" 2>/dev/null || true
  fi
  x=$1
  if [ -z "${x}" ]; then
    x=1;
  fi
  cores=$(echo "$(nproc) * ${x}" | bc)
}

parallel_args() {
  PARALLEL_ARGS=(
    '--halt-on-error=now,fail=1'
    '--halt=now,fail=1'
    '--retries=3'
    "--load=${cores}"
    "--joblog=${joblog}"
    "--max-procs=${cores}"
    "--will-cite"
  )
}

if [ "${1}" = "--python-batch" ]; then
  shift
  batch=$1
  py=$2
  list=$3
  candidates=$4
  parallel_prepare 1
  joblog="${candidates}.parallel.log"
  parallel_args
  parallel "${PARALLEL_ARGS[@]}" --quote --xargs -n "${batch}" \
    python3 "${py}" -- "${list}" :::: "${candidates}"
  exit 0
fi

jobs=$1
x=$2
parallel_prepare "${x}"
joblog="${jobs}.log"
parallel_args
uniq "${jobs}" | parallel "${PARALLEL_ARGS[@]}"
