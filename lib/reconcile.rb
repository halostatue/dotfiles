#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require "open3"

class Reconcile
  SECTIONS = %w[ports brew mas gh mise vscode].freeze

  KIND_ORDER = %i[missing extra changed].freeze

  # Installed with macOS, never through `mas install`.
  APPLE_MAS = %w[
    682658836 408981434
    409183694 409203825 409201541
    361285480 361304891 361309726
  ].freeze

  ROLE_DATA = <<~TMPL
    {{- toJson (dict
          "roles" (prepend .roles "base")
          "defrole" .defrole
          "selected" (includeTemplate "roles/selected" . | fromJson)) -}}
  TMPL

  def run(argv)
    usage(0) if argv.intersect?(%w[-h --help -? help])

    sections = argv.empty? ? SECTIONS : argv
    unknown = sections - SECTIONS
    abort "Error: unknown section(s) #{unknown.join(", ")} (known: #{SECTIONS.join(", ")})" unless unknown.empty?

    drift = sections.sum { report(it, send(:"check_#{it}")) }
    exit(drift.zero? ? 0 : 1)
  end

  private

  def usage(code)
    puts <<~USAGE
      Usage: #{File.basename($PROGRAM_NAME)} [SECTION...]

      Compare packages declared in home/.chezmoidata/roles with what is installed.

        missing  declared by a selected role, not installed
        extra    installed, not declared by a selected role
        changed  installed with other variants or versions than declared

      Owners are listed for each finding, including roles that are not selected
      and `cond` entries, e.g. `extra  dockhand  macports (not selected)`.

      Sections: #{SECTIONS.join(", ")} (default: all). Exits 1 on any drift.
    USAGE

    exit code
  end

  def capture(*cmd)
    out, err, status = Open3.capture3(*cmd)
    abort "Error: `#{cmd.join(" ")}` failed: #{err.strip}" unless status.success?

    out
  end

  def lines(*cmd) = capture(*cmd).lines(chomp: true).reject(&:empty?)

  def have?(cmd)
    ENV.fetch("PATH", "").split(File::PATH_SEPARATOR).any? { File.executable?(File.join(it, cmd)) }
  end

  def role_data = @role_data ||= JSON.parse(capture("chezmoi", "execute-template", ROLE_DATA))

  def selected = role_data["selected"]

  def defrole = role_data["defrole"]

  def roles = role_data["roles"]

  # -- ownership ---------------------------------------------------------------

  def declares?(hash, path, name)
    found = hash.dig(*path)
    found.is_a?(Hash) && found.key?(name)
  end

  # ["base"], ["dev-extra (if-role: personal)"], ["macports (not selected)"]
  def owners(path, name)
    defrole.flat_map do |role, defn|
      notes = roles.include?(role) ? [] : ["not selected"]
      found = []
      found << label(role, notes) if declares?(defn, path, name)

      (defn["cond"] || []).each do |cond|
        next unless declares?(cond, path, name)

        test = cond.find { |key, _| key.start_with?("if-") }
        found << label(role, [test&.join(": "), *notes].compact)
      end

      found
    end
  end

  def label(role, notes) = notes.empty? ? role : "#{role} (#{notes.join(", ")})"

  def finding(kind, path, name, shown = name, detail = nil)
    {kind:, name: shown, detail: detail || owners(path, name).join(", ")}
  end

  # Compares declared keys at `path` in the selected role data against `have`.
  def compare(path, have, prefix: nil)
    want = (selected.dig(*path) || {}).keys
    show = ->(name) { prefix ? "#{prefix} #{name}" : name }

    (want - have).map { finding(:missing, path, it, show.call(it)) } +
      (have - want).map { finding(:extra, path, it, show.call(it)) }
  end

  def skip(section, cmd)
    warn "#{section}: skipped, #{cmd} is not installed"
    nil
  end

  # -- sections ----------------------------------------------------------------

  def check_ports
    return skip("ports", "port") unless have?("port")

    ports = selected["ports"] || {}
    declared = ports["install"] || {}
    unrequested = ports["setunrequested"] || {}

    # "  eza @0.23.5_1+git (active)" => {"eza" => ["git"]}
    installed = lines("port", "-q", "installed", "requested", "and", "active").to_h do |line|
      name, version = line.split
      [name, version.split("+").drop(1)]
    end

    findings = declared.filter_map do |name, value|
      have = installed[name]
      next finding(:missing, %w[ports install], name) if have.nil?

      want = port_variants(value)
      next if want.all? { |sign, variant| (sign == "+") == have.include?(variant) }

      have_text = have.empty? ? "none" : have.map { "+#{it}" }.join
      finding(:changed, nil, name, name, "want #{want.join}, have #{have_text}")
    end

    (installed.keys - declared.keys).each do |name|
      findings <<
        if unrequested.key?(name)
          finding(:changed, nil, name, name, "requested, declared setunrequested")
        else
          finding(:extra, %w[ports install], name)
        end
    end

    findings + port_selects(ports["select"] || {})
  end

  # nil, "a description", "+git", or {"description" => ..., "variants" => "+doc-x11"}
  def port_variants(value)
    value = value["variants"] if value.is_a?(Hash)
    return [] unless value.is_a?(String) && value.start_with?("+", "-")

    value.scan(/([+-])([^+\-\s]+)/)
  end

  def port_selects(declared)
    # "Name  Selected  Options" header, then a "====" rule
    current = lines("port", "select", "--summary").drop(2).to_h { it.split.first(2) }

    declared.filter_map do |group, port|
      next if current[group] == port

      finding(:changed, nil, group, "select #{group}", "want #{port}, have #{current[group] || "none"}")
    end
  end

  def check_brew
    return skip("brew", "brew") unless have?("brew")

    taps = lines("brew", "tap").reject { it.start_with?("homebrew/") }
    # Tap formulae are listed as "owner/tap/name"; roles declare "name".
    formulae = lines("brew", "list", "--formula", "--installed-on-request").map { it.split("/").last }
    fonts, casks = lines("brew", "list", "--cask", "-1").partition { it.start_with?("font-") }

    compare(["taps"], taps, prefix: "tap") +
      compare(["formulae"], formulae, prefix: "formula") +
      compare(["casks"], casks, prefix: "cask") +
      compare(["fonts"], fonts.map { it.delete_prefix("font-") }, prefix: "font")
  end

  def check_mas
    return skip("mas", "mas") unless have?("mas")

    # "1569813296  1Password for Safari  (8.12.50)"
    installed = lines("mas", "list").to_h do |line|
      id, rest = line.strip.split(" ", 2)
      [id, rest.sub(/\s*\([^)]*\)\s*\z/, "").strip]
    end

    names = (selected["mas"] || {}).merge(installed)

    compare(["mas"], installed.keys - APPLE_MAS).each { it[:name] = "#{it[:name]} #{names[it[:name]]}" }
  end

  def check_gh
    return skip("gh", "gh") unless have?("gh")

    # "gh stack\tgithub/gh-stack\tv0.3.0"; no header line when not on a terminal
    compare(["gh"], lines("gh", "extension", "list").map { it.split("\t")[1] })
  end

  def check_mise
    return skip("mise", "mise") unless have?("mise")

    want = (selected["mise"] || {}).flat_map do |group, tools|
      (tools || {}).map do |tool, value|
        {key: (group == "base") ? tool : "#{group}:#{tool}", path: ["mise", group], tool:, version: mise_version(value)}
      end
    end

    have = JSON.parse(capture("mise", "ls", "--global", "--json"))

    findings = want.filter_map do |w|
      entries = have[w[:key]] || []
      next finding(:missing, w[:path], w[:tool], w[:key]) if entries.none? { it["installed"] }
      next if entries.any? { it["requested_version"] == w[:version] }

      have_text = entries.map { it["requested_version"] }.join(", ")
      finding(:changed, nil, w[:key], w[:key], "want #{w[:version]}, have #{have_text}")
    end

    (have.keys - want.map { it[:key] }).each do |key|
      group, tool = key.include?(":") ? key.split(":", 2) : ["base", key]
      findings << finding(:extra, ["mise", group], tool, key)
    end

    findings
  end

  # nil, "1.27", or {"version" => "24", "postinstall" => ...}
  def mise_version(value)
    value = value["version"] if value.is_a?(Hash)
    value.nil? ? "latest" : value.to_s
  end

  def check_vscode
    return skip("vscode", "code") unless have?("code")

    # Extension IDs are case-insensitive; report them as the roles spell them.
    declared = (selected["vscode"] || {}).keys.to_h { [it.downcase, it] }
    have = lines("code", "--list-extensions").map { declared[it.downcase] || it }

    compare(["vscode"], have)
  end

  # -- output ------------------------------------------------------------------

  def report(section, findings)
    return 0 if findings.nil?

    if findings.empty?
      puts "#{section}: no drift"
      return 0
    end

    findings = findings.sort_by { [KIND_ORDER.index(it[:kind]), it[:name].downcase] }
    width = findings.map { it[:name].length }.max

    puts "#{section}:"
    findings.each do |f|
      puts "  #{f[:kind].to_s.ljust(7)}  #{f[:name].ljust(width)}  #{f[:detail]}".rstrip
    end

    findings.size
  end
end

Reconcile.new.run(ARGV)
