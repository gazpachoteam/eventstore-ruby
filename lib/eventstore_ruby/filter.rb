module EventStoreRuby
  # Factory/helper for building EventFilter objects conveniently.
  # Usage: EventStoreRuby.create_filter(%w[UserCreated], [{ 'user_id' => 42 }])
  def create_filter(event_types, payload_predicates = nil)
    EventFilter.new(event_types: event_types, payload_predicates: payload_predicates)
  end

  module_function :create_filter

  # Build an EventQuery combining multiple EventFilter objects with OR
  # semantics. Example:
  #   f1 = create_filter(['UserCreated'])
  #   f2 = create_filter(['OrderPlaced'])
  #   query = create_query([f1, f2])
  def create_query(filters)
    EventQuery.new(filters: filters)
  end

  module_function :create_query
end 