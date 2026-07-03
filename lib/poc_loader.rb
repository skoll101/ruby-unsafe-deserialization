require 'erb'
require_relative 'poc_registry'

class PocLoader
  attr_reader :pocs_path, :repo_root

  # load_script_pocs: whether to load .rb PoC files (they will execute on load)
  def initialize(pocs_path: 'pocs', load_script_pocs: true, repo_root: Dir.pwd)
    @pocs_path = pocs_path
    @repo_root = repo_root
    PocRegistry.clear!
    load_script_pocs ? load_script_pocs_files : nil
  end

  # Loads Ruby PoC files. These files execute at load time and should call PocRegistry.register.
  def load_script_pocs_files
    Dir[File.join(pocs_path, '*.rb')].sort.each do |f|
      begin
        load f
      rescue => e
        warn "Warning: failed to load script PoC #{f}: #{e.class}: #{e}"
      end
    end
  end

  def script_pocs
    PocRegistry.all_names
  end

  def template_pocs
    Dir[File.join(pocs_path, '*.erb')].map { |p| File.basename(p, '.erb') }.sort
  end

  # Build the final payload using the selected PoC
  # mode: 'script', 'template', or 'auto'
  def build(poc_name:, payload:, mode: 'auto')
    mode = mode.to_s.downcase
    if mode == 'auto'
      if PocRegistry.get(poc_name)
        mode = 'script'
      elsif template_pocs.include?(poc_name)
        mode = 'template'
      else
        raise "PoC '#{poc_name}' not found in script or template lists"
      end
    end

    case mode
    when 'script'
      generator = PocRegistry.get(poc_name)
      raise "Script PoC '#{poc_name}' not registered" unless generator
      # generator must return a string (binary safe)
      res = generator.call(payload.to_s)
      return res.is_a?(String) ? res : res.to_s
    when 'template'
      path = File.join(pocs_path, "#{poc_name}.erb")
      raise "Template PoC file not found: #{path}" unless File.exist?(path)
      template = File.read(path)
      erb = ERB.new(template, trim_mode: '-')
      payload_escaped = payload.to_s
      erb.result_with_hash(payload: payload_escaped)
    else
      raise "Unknown mode: #{mode}"
    end
  end
end
