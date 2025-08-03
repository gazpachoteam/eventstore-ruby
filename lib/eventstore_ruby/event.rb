module EventStoreRuby
  # Base application-level event.
  # Immutable: attributes are frozen after initialization.
  class Event
    attr_reader :event_type, :payload

    def initialize(event_type:, payload: {})
      @event_type = event_type.to_s.freeze
      @payload    = payload.freeze
      freeze
    end
  end

  # Persisted event enriched with sequence number and timestamp.
  class EventRecord < Event
    attr_reader :sequence_number, :timestamp

    def initialize(sequence_number:, timestamp: Time.now, event_type:, payload: {})
      @sequence_number = Integer(sequence_number)
      @timestamp       = timestamp
      super(event_type: event_type, payload: payload)
    end
  end
end 