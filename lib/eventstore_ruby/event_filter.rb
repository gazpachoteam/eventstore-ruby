module EventStoreRuby
  # Describes the subset of events to select when querying the store.
  # Immutable and thread-safe.
  class EventFilter
    attr_reader :event_types, :payload_predicates

    # event_types: [String] (required, can be empty for "all types")
    # payload_predicates: Array<Hash> (optional) – each hash is a partial payload that must match.
    def initialize(event_types:, payload_predicates: nil)
      unless event_types.is_a?(Array) && event_types.all? { |t| t.is_a?(String) }
        raise ArgumentError, 'event_types must be an array of strings'
      end

      @event_types = event_types.freeze
      @payload_predicates = payload_predicates&.map(&:freeze)&.freeze
      freeze
    end
  end
end 