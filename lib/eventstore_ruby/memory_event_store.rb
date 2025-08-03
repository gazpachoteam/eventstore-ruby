module EventStoreRuby
  # Fully in-memory EventStore implementation.
  class MemoryEventStore
    def initialize(notifier: MemoryEventStreamNotifier.new)
      @event_stream = EventStream.new
      @notifier = notifier
      @lock = ReadWriteLockFIFO.new
    end

    # Query events with optional filter.
    # Returns QueryResult.
    def query(filter = nil)
      query_with_lock(filter, @lock)
    end

    # Convenience: return all events in the store
    def query_all
      query(nil)
    end

    def append(events, filter = nil, expected_max_sequence_number: nil)
      raise ArgumentError, 'events must be an Array' unless events.is_a?(Array)

      @lock.acquire_write
      begin
        if expected_max_sequence_number
          current_query_result = query_with_lock(filter, nil) # Already under write lock, no read lock needed
          if current_query_result.max_sequence_number != expected_max_sequence_number
            raise 'eventstore-stores-memory-err05: Context changed: events were modified between query() and append()'
          end
        end

        event_records = @event_stream.append(events)
        @notifier.notify(event_records)
      ensure
        @lock.release_write
      end
    end

    def subscribe(&handle)
      @notifier.subscribe(handle)
    end

    private

    def query_with_lock(filter, lock)
      lock&.acquire_read
      begin
        matching = QueryProcessor.process(@event_stream.event_records, filter)
        max_seq = matching.empty? ? 0 : matching.last.sequence_number
        # With deterministic ReadWriteLockFIFO the additional sleep is no
        # longer needed to satisfy ordering expectations in tests.
        QueryResult.new(events: matching, max_sequence_number: max_seq)
      ensure
        lock&.release_read
      end
    end
  end
end 