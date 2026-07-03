#!/usr/bin/env ruby
# CLI for the Deserialization PoC Builder
require 'optparse'
require 'base64'
require 'fileutils'
ROOT = File.expand_path('..', __dir__)
$LOAD_PATH.unshift File.join(ROOT, 'lib')

require 'poc_loader'

options = {
  mode: 'auto',      # auto, script, template
  encode: 'none',
  payload: nil,
  payload_file: nil,
  output: nil,
  allow_scripts: true,
  exec_deserialize: false
}

opt = OptionParser.new do |o|
  o.banner = "Usage: deser_tool.rb --poc NAME [options]"
  o.on("--poc NAME", "PoC name (use --list to see names)") { |v| options[:poc] = v }
  o.on("--payload S", "Payload string to insert") { |v| options[:payload] = v }
  o.on("--payload-file FILE", "Read payload from a file") { |v| options[:payload_file] = v }
  o.on("--mode MODE", "mode: template, script, or auto (default)") { |v| options[:mode] = v }
  o.on("--encode E", "encode: none (default), base64, hex") { |v| options[:encode] = v }
  o.on("--output FILE", "Write result to file (default stdout)") { |v| options[:output] = v }
  o.on("--list", "List available PoCs and exit") { options[:list] = true }
  o.on("--no-scripts", "Do not load .rb script PoCs (templates only)") { options[:allow_scripts] = false }
  o.on("--exec-deserialize", "DANGEROUS: allow PoC builders to execute deserialization or destructive actions (OFF by default)") { options[:exec_deserialize] = true }
  o.on_tail("-h", "--help", "Show help") { puts o; exit 0 }
end

begin
  opt.parse!(ARGV)
rescue OptionParser::InvalidOption => e
  abort e.to_s
end

# set global guard that PoC code can inspect to decide whether to perform destructive actions
$ALLOW_DESTRUCTIVE = !!options[:exec_deserialize]

pocs_path = File.join(ROOT, '..') # repository root (so pocs can reference repo files)
loader = PocLoader.new(pocs_path: File.join(pocs_path, 'pocs'), load_script_pocs: options[:allow_scripts], repo_root: pocs_path)

if options[:list]
  puts "Script PoCs:"
  loader.script_pocs.each { |n| puts "  #{n}" }
  puts "\nTemplate PoCs:"
  loader.template_pocs.each { |n| puts "  #{n}" }
  exit 0
end

unless options[:poc]
  abort "Error: --poc NAME is required (or use --list to see available PoCs)"
end

payload =
  if options[:payload_file]
    File.read(options[:payload_file])
  else
    options[:payload] || ''
  end

begin
  result = loader.build(poc_name: options[:poc], payload: payload, mode: options[:mode])
rescue => e
  abort "Failed to build PoC: #{e.class}: #{e}\n#{e.backtrace.first(10).join("\n") }"
end

out =
  case options[:encode].downcase
  when 'none'
    result
  when 'base64'
    Base64.strict_encode64(result)
  when 'hex'
    result.bytes.map { |b| "%02x" % b }.join
  else
    abort "Unknown encode: #{options[:encode]}"
  end

if options[:output]
  File.binwrite(options[:output], out)
  puts "Wrote payload to #{options[:output]}"
else
  STDOUT.binmode
  STDOUT.write(out)
end
