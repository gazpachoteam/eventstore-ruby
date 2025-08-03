module EventStoreRuby
  # In-memory append-only event sequence.
  class EventStream
    attr_reader :event_records

    def initialize
      @event_records = []
      @last_sequence_number = 0
      @mutex = Mutex.new
    end

    # Appends Event objects, returns newly created EventRecord objects.
    def append(events)
      raise ArgumentError, 'events must be an Array' unless events.is_a?(Array)

      @mutex.synchronize do
        records = events.map do |event|
          EventRecord.new(
            sequence_number: (@last_sequence_number += 1),
            timestamp: Time.now,
            event_type: event.event_type,
            payload: event.payload
          )
        end
        @event_records.concat(records)
        records
      end
    end
  end
end 