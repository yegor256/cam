# frozen_string_literal: true

# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

require 'octokit'

# Return one licensed repository per year, then an empty page.
module DiscoverySearch
  def search_repositories(query, per_page:, page:)
    raise 'Unexpected page size' unless per_page == 1

    File.open(ENV.fetch('CAM_QUERY_LOG'), 'a') { |file| file.puts(query) }
    year = query.match(/created:(\d{4})-01-01/)[1].to_i
    repo = { full_name: "test/repo-#{year}", created_at: Time.utc(year, 1, 1), license: { key: 'mit' } }
    { items: page.zero? ? [repo] : [] }
  end
end

Octokit::Client.prepend(DiscoverySearch)
