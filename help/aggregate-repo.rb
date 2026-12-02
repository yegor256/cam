#!/usr/bin/env ruby
# frozen_string_literal: true

# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

# Aggregate all measurements of one repository into CSV files, in one pass.
# For every "X.java.m" file in the measurements directory, every "X.java.m.M"
# file next to it goes as a line into "M.csv", while the values of the given
# metrics go into "all.csv", formatted the same way as "help/float.sh" does.
# Existing CSV files are appended. Prints the number of ".m" files found and
# the sum of all values in "all.csv".
#
# Usage: aggregate-repo.rb <measurements-dir> <data-dir> <metrics>

require 'bigdecimal'
require 'fileutils'
require 'find'

dir, ddir, metrics = ARGV
metrics = metrics.to_s.split

def csv(java)
  java.gsub(',', '\\,')
end

def float(num)
  return '0.000' if num.strip.empty?
  return num if num == 'NaN'
  sci = /\A-?[0-9]*\.?[0-9]+[eE][-+]?[0-9]+\z/.match?(num)
  raise "The value '#{num}' is not a float" unless sci || /\A-?[0-9]*\.?[0-9]+\z/.match?(num)
  big = BigDecimal(num.sub(/\A(-?)\./, '\10.'))
  big = big.round(10) if sci
  thousandths((big * 1000).truncate)
end

def thousandths(num)
  "#{'-' if num.negative?}#{num.abs / 1000}.#{format('%03d', num.abs % 1000)}"
end

def append(path, head, rows)
  FileUtils.mkdir_p(File.dirname(path))
  fresh = !File.size?(path)
  File.open(path, 'a') do |f|
    f.write(head) if fresh
    f.write(rows.join)
  end
end

files = Hash.new { |h, k| h[k] = [] }
Find.find(dir) { |f| files[File.dirname(f)] << File.basename(f) if File.file?(f) }
ms = files.flat_map { |d, names| names.select { |n| n.end_with?('.m') }.map { |n| File.join(d, n) } }.sort
lines = Hash.new { |h, k| h[k] = [] }
all = []
sum = nil
ms.each do |m|
  java = m.delete_prefix(dir).delete_suffix('.m')
  prefix = "#{File.basename(m)}."
  files[File.dirname(m)].select { |n| n.start_with?(prefix) }.sort.each do |n|
    lines[n.delete_prefix(prefix)] << "#{csv(java)},#{File.read(File.join(File.dirname(m), n)).sub(/\n+\z/, '')}\n"
  end
  row = metrics.map do |a|
    v = "#{m}.#{a}"
    next '-' unless File.exist?(v)
    value = float(File.read(v).sub(/\n+\z/, ''))
    sum = (sum || BigDecimal(0)) + BigDecimal(value) unless value == 'NaN'
    value
  end
  all << "#{csv(java)}#{row.map { |v| ",#{v}" }.join}\n"
end
lines.each { |metric, rows| append(File.join(ddir, "#{metric}.csv"), "java_file,#{metric}\n", rows) }
append(File.join(ddir, 'all.csv'), "java_file#{metrics.map { |a| ",#{a}" }.join}\n", all) unless ms.empty?
puts "#{ms.size} #{sum.nil? ? '0' : float(sum.to_s('F'))}"
