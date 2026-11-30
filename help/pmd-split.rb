#!/usr/bin/env ruby
# frozen_string_literal: true

# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

# Split a CSV report of PMD, made for a whole repository, into one
# small file per Java file. Every line of such a file is a rule name,
# a TAB, and the description of the violation. Files without
# violations don't get a file at all.
#
# Usage: pmd-split.rb <report.csv> <repository-dir> <output-dir>

require 'csv'
require 'fileutils'
require 'pathname'

report, base, out = ARGV
base = Pathname.new(File.expand_path(base))
lines = Hash.new { |h, k| h[k] = [] }
CSV.foreach(report, headers: true) do |row|
  rel = Pathname.new(File.expand_path(row['File'])).relative_path_from(base).to_s
  next if rel.start_with?('..')
  lines[rel] << "#{row['Rule']}\t#{row['Description'].to_s.gsub(/\s+/, ' ')}"
end
lines.each do |rel, list|
  path = File.join(out, "#{rel}.txt")
  FileUtils.mkdir_p(File.dirname(path))
  File.write(path, "#{list.join("\n")}\n")
end
