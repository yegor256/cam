#!/usr/bin/env ruby
# frozen_string_literal: true

# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

# Summarize all measurements, in one walk through them. For every metric,
# a "<metric>.csv" file is made in the output directory, with one line per
# repository: the count, sum, average, median, min, and max of all
# non-negative integer values of the metric. Fractions are printed the way
# "bc" prints them with "scale=2".
#
# Usage: summarize.rb <measurements-dir> <repos-list> <output-dir>

require 'fileutils'
require 'find'

dir, list, out = ARGV

def fraction(num, den)
  q = num * 100 / den
  return '0' if q.zero?
  "#{q / 100 unless q < 100}.#{format('%02d', q % 100)}"
end

def median(values)
  sorted = values.sort
  mid = sorted.size / 2
  return sorted[mid].to_s if sorted.size.odd?
  fraction(sorted[mid - 1] + sorted[mid], 2)
end

def row(repo, values)
  return "#{repo},0,0,0,0,999999,0\n" if values.empty?
  sum = values.sum
  stats = [values.size, sum, fraction(sum, values.size), median(values), [999_999, *values].min, [0, *values].max]
  "#{[repo, *stats].join(',')}\n"
end

metrics = {}
rows = Hash.new { |h, k| h[k] = [] }
repos = File.exist?(list) ? File.readlines(list, chomp: true) : []
Find.find(dir) do |f|
  next unless File.basename(f).include?('.m.') && File.file?(f)
  metrics[File.extname(f).delete_prefix('.')] = true
end
repos.each do |repo|
  base = File.join(dir, repo)
  next unless File.directory?(base)
  values = Hash.new { |h, k| h[k] = [] }
  Find.find(base) do |f|
    next unless File.file?(f)
    metric = File.extname(f).delete_prefix('.')
    next unless metrics.key?(metric)
    value = File.read(f).sub(/\n+\z/, '')
    found = values[metric]
    found << value.to_i if /\A[0-9]+\z/.match?(value)
  end
  values.each { |metric, vs| rows[metric] << row(repo, vs) }
end
FileUtils.mkdir_p(out)
metrics.each_key.sort.each do |metric|
  path = File.join(out, "#{metric}.csv")
  File.write(path, "repository,count,sum,average,mean,min,max\n#{rows[metric].join}")
  puts "Metric #{metric} summarized in #{path}."
end
puts "All #{metrics.size} metrics summarized into #{out}."
