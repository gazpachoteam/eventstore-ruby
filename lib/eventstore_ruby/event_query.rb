# frozen_string_literal: true

module EventStoreRuby
  # EventQuery represents a logical OR composition of multiple EventFilter
  # instances. An event matches the query if it matches at least one of the
  # contained filters.
  class EventQuery
    attr_reader :filters

    def initialize(filters:)
      unless filters.is_a?(Array) && filters.all? { |f| f.is_a?(EventFilter) }
        raise ArgumentError, 'filters must be an Array<EventFilter>'
      end
      raise ArgumentError, 'filters array cannot be empty' if filters.empty?

      @filters = filters.freeze
      freeze
    end
  end
end 