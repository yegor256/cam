#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

set -e -o pipefail

"${LOCAL}/help/summarize.rb" "${TARGET}/measurements" "${TARGET}/temp/repos-to-aggregate.txt" "${TARGET}/data/summary"
