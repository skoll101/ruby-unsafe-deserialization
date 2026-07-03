# Simple registry for script-style PoCs.
# Script PoC files should call PocRegistry.register('name') { |payload| ... }
class PocRegistry
  @registry = {}

  class << self
    def register(name, &blk)
      raise ArgumentError, "name required" unless name && blk
      @registry[name.to_s] = blk
    end

    def get(name)
      @registry[name.to_s]
    end

    def all_names
      @registry.keys.sort
    end

    def clear!
      @registry.clear
    end
  end
end
