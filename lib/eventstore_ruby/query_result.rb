module EventStoreRuby
  # Result object returned from EventStore#query.
  # Contains the matching events and the max sequence_number observed.
  class QueryResult
    attr_reader :events, :max_sequence_number

    def initialize(events:, max_sequence_number: 0)
      @events = events.freeze
      @max_sequence_number = Integer(max_sequence_number)
      freeze
    end
  end
end 