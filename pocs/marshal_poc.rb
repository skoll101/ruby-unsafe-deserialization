# Example PoC that constructs a Marshal.dump payload containing the supplied payload string.
# This demonstrates binary payload creation.
PocRegistry.register('marshal_string') do |payload|
  Marshal.dump(payload.to_s)
end
