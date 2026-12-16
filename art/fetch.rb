# frozen_string_literal: true

# Counts my commits and languages across every repository I started (forks
# left out) and writes the totals into art/data/activity.json. Only totals
# are kept, never names, because most of the repositories are private.
#
#   bundle exec ruby art/fetch.rb     # needs the gh command, signed in
#
# With a token that cannot see private repositories it stops and keeps the
# old file, so the picture never shrinks by accident.
require "json"
require "open3"
require "date"
require "time"

# With soft: true a failure answers nil instead of stopping, so one part the
# token cannot read keeps its old numbers and the rest is still counted.
def graphql(query, soft: false, **vars)
  args = ["api", "graphql", "-f", "query=#{query}"]
  vars.each { |k, v| args += ["-F", "#{k}=#{v}"] unless v.nil? }
  out, err, status = Open3.capture3("gh", *args)
  unless status.success?
    abort "gh failed, keeping the old data: #{err}" unless soft

    warn "skipped, kept the old numbers: #{err.strip}"
    return nil
  end
  JSON.parse(out).fetch("data")
end

REPOS = <<~GRAPHQL
  query($after: String) {
    viewer {
      id
      repositories(first: 50, after: $after, ownerAffiliations: OWNER, isFork: false) {
        pageInfo { hasNextPage endCursor }
        nodes {
          name isPrivate stargazerCount createdAt
          languages(first: 20) { edges { size node { name } } }
          defaultBranchRef { name }
        }
      }
    }
  }
GRAPHQL

COMMITS = <<~GRAPHQL
  query($name: String!, $author: ID!, $after: String) {
    viewer {
      repository(name: $name) {
        defaultBranchRef { target { ... on Commit {
          history(first: 100, after: $after, author: { id: $author }) {
            pageInfo { hasNextPage endCursor }
            nodes { committedDate }
          }
        } } }
      }
    }
  }
GRAPHQL

path = File.expand_path("data/activity.json", __dir__)
before = File.exist?(path) ? JSON.parse(File.read(path)) : nil

repos = []
me = nil
after = nil
loop do
  page = graphql(REPOS, after:)["viewer"]
  me = page["id"]
  repos.concat(page["repositories"]["nodes"])
  break unless page["repositories"]["pageInfo"]["hasNextPage"]

  after = page["repositories"]["pageInfo"]["endCursor"]
end

languages = Hash.new(0)
months = Hash.new(0)
days = Hash.new(0)
hours = Array.new(24, 0)
weekdays = Array.new(7, 0)
punch = Array.new(7) { Array.new(24, 0) }
TOKYO = "+09:00"
last = nil

repos.each do |repo|
  repo["languages"]["edges"].each { |edge| languages[edge["node"]["name"]] += edge["size"] }
  next unless repo["defaultBranchRef"]

  cursor = nil
  loop do
    history = graphql(COMMITS, name: repo["name"], author: me, after: cursor)
              .dig("viewer", "repository", "defaultBranchRef", "target", "history")
    break unless history

    history["nodes"].each do |commit|
      at = Time.iso8601(commit["committedDate"]).getlocal(TOKYO)
      months[at.strftime("%Y-%m")] += 1
      days[at.strftime("%Y-%m-%d")] += 1
      hours[at.hour] += 1
      weekdays[at.wday] += 1
      punch[at.wday][at.hour] += 1
      last = [at, repo["isPrivate"] ? nil : repo["name"]] if last.nil? || at > last[0]
    end
    break unless history["pageInfo"]["hasNextPage"]

    cursor = history["pageInfo"]["endCursor"]
  end
end

# Every star my repositories have received, with its date. A public
# repository's stars are public, so they are read without any token. A private one is named only by a short
# key, never its name; if its stars cannot be read, its star count is used
# and new stars are dated today.
STARS = <<~GRAPHQL
  query($name: String!) { viewer { repository(name: $name) {
    stargazers(first: 100, orderBy: {field: STARRED_AT, direction: ASC}) { edges { starredAt } }
  } } }
GRAPHQL

def public_stars(owner, name)
  require "net/http"
  dates = []
  (1..20).each do |page|
    uri = URI("https://api.github.com/repos/#{owner}/#{name}/stargazers?per_page=100&page=#{page}")
    request = Net::HTTP::Get.new(uri, "Accept" => "application/vnd.github.star+json", "User-Agent" => "profile-redraw")
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true) { |http| http.request(request) }
    unless response.is_a?(Net::HTTPSuccess)
      warn "skipped the stars of one public repository: HTTP #{response.code}"
      return nil
    end
    list = JSON.parse(response.body)
    dates.concat(list.map { _1["starred_at"][0, 10] })
    break if list.size < 100
  end
  dates
end

require "digest"
owner = graphql("query { viewer { login } }").dig("viewer", "login")
old_stars = before&.fetch("stars", nil) || []
starred = []
repos.select { |repo| repo["stargazerCount"].positive? }.each do |repo|
  if repo["isPrivate"]
    key = Digest::SHA256.hexdigest(repo["name"])[0, 8]
    edges = graphql(STARS, soft: true, name: repo["name"])&.dig("viewer", "repository", "stargazers", "edges")
    dates = edges&.map { _1["starredAt"][0, 10] }
    unless dates
      dates = old_stars.select { _1["key"] == key }.map { _1["at"] }.sort.first(repo["stargazerCount"])
      dates += [Date.today.iso8601] * (repo["stargazerCount"] - dates.size)
    end
    dates.each { |at| starred << { "at" => at, "repo" => nil, "key" => key } }
  else
    dates = public_stars(owner, repo["name"]) ||
            old_stars.select { _1["repo"] == repo["name"] }.map { _1["at"] }
    dates.each { |at| starred << { "at" => at, "repo" => repo["name"] } }
  end
end
starred = starred.sort_by { [_1["at"], _1["repo"].to_s] }

# Lines I added and deleted each week, from GitHub's own statistics. GitHub
# works them out only when asked (it answers 202 until they are ready), so
# every repository is asked once to start the work, then again in rounds.
# If many are still not ready, the old numbers stay.
def stats(owner, name, me)
  out, _err, status = Open3.capture3("gh", "api", "-i", "repos/#{owner}/#{name}/stats/contributors")
  head, body = out.split(/\r?\n\r?\n/, 2)
  code = head.to_s.lines.first.to_s.split[1] # "HTTP/2.0 200 OK"
  return :later if code == "202"
  return [] if code == "204"
  return :failed unless status.success? && code == "200"

  mine = JSON.parse(body.to_s.empty? ? "[]" : body).find { |c| c.dig("author", "login") == me }
  mine ? mine["weeks"] : []
end

login = graphql("query { viewer { login } }").dig("viewer", "login")
tide = Hash.new { |h, k| h[k] = [0, 0] }
waiting = repos.map { _1["name"] }
failed = 0
5.times do |round|
  sleep 15 if round.positive?
  waiting = waiting.select do |name|
    weeks = stats(login, name, login)
    next true if weeks == :later
    (failed += 1; next false) if weeks == :failed

    weeks.each do |week|
      next if week["a"].zero? && week["d"].zero?

      day = Time.at(week["w"]).utc.to_date.iso8601
      tide[day][0] += week["a"]
      tide[day][1] += week["d"]
    end
    false
  end
  break if waiting.empty?
end
missing = waiting.size + failed
if missing > repos.size / 10
  warn "#{missing} repositories had no statistics yet; kept the old tide"
  tide = before&.fetch("tide", nil) || {}
else
  tide = tide.sort.to_h
end

downloads = begin
  require "net/http"
  JSON.parse(Net::HTTP.get(URI("https://rubygems.org/api/v1/gems/asobi.json"))).fetch("downloads")
rescue StandardError
  nil
end

PULLS = <<~GRAPHQL
  query($after: String) { viewer { pullRequests(first: 100, after: $after) {
    pageInfo { hasNextPage endCursor } nodes { createdAt state }
  } } }
GRAPHQL
pulls = []
cursor = nil
loop do
  page = graphql(PULLS, soft: true, after: cursor)&.dig("viewer", "pullRequests")
  unless page
    pulls = before&.fetch("pulls", nil) || []
    break
  end

  pulls.concat(page["nodes"].map { |pr| { "at" => pr["createdAt"][0, 10], "state" => pr["state"].downcase } })
  break unless page["pageInfo"]["hasNextPage"]

  cursor = page["pageInfo"]["endCursor"]
end

private_count = repos.count { |repo| repo["isPrivate"] }
if private_count.zero? && before && before["private"].to_i.positive?
  abort "This token sees no private repositories, keeping the old data."
end

data = {
  "repositories" => repos.size,
  "private" => private_count,
  "commits" => months.values.sum,
  "months" => months.sort.to_h,
  "days" => days.select { |day, _| day >= (Date.today - 371).iso8601 }.sort.to_h,
  "hours" => hours,
  "weekdays" => weekdays,
  "punch" => punch,
  "started" => repos.map { |repo| { "year" => repo["createdAt"][0, 4].to_i, "public" => !repo["isPrivate"] } }
                    .sort_by { _1["year"] },
  "pulls" => pulls.sort_by { _1["at"] },
  "languages" => languages.sort_by { |_, size| -size }.to_h,
  "stars" => starred,
  "tide" => tide,
  "last_commit" => last && { "at" => last[0].iso8601, "repo" => last[1] },
  "asobi_downloads" => downloads || before&.dig("asobi_downloads")
}
if before && before.reject { |k, _| k == "as_of" || k == "note" } == data
  puts "Nothing new."
  exit
end

File.write(path, JSON.pretty_generate(
  { "as_of" => Date.today.iso8601,
    "note" => "Totals over every repository I started (forks left out): my commits on default branches by month, by day for the last year, by hour and weekday in Japan time, bytes of each language, every star my repositories have received (repository named only when public), my latest commit, lines I added and deleted each week, and asobi's downloads. No names." }.merge(data)
) + "\n")
puts "#{data["repositories"]} repositories, #{data["commits"]} commits, #{data["languages"].size} languages."
