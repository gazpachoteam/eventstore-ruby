require_relative 'test_helper'

class EventQueryTest < Minitest::Test
  include EventStoreRuby
  include EventStoreRuby::Postgres

  def setup
    @event_stream = EventStream.new
    @event_stream.append([
      Event.new(event_type: 'UserCreated', payload: {id: 1}),
      Event.new(event_type: 'OrderPlaced', payload: {order_id: 10}),
      Event.new(event_type: 'UserCreated', payload: {id: 2})
    ])
  end

  def test_query_processor_matches_any_filter
    f1 = EventStoreRuby.create_filter(['UserCreated'])
    f2 = EventStoreRuby.create_filter(['OrderPlaced'])
    query = EventStoreRuby.create_query([f1, f2])

    result = EventStoreRuby::QueryProcessor.process(@event_stream.event_records, query)
    assert_equal 3, result.size
    assert_equal %w[UserCreated OrderPlaced UserCreated], result.map(&:event_type)
  end

  def test_postgres_query_builder_or_conditions
    f1 = EventStoreRuby.create_filter(['UserCreated'])
    f2 = EventStoreRuby.create_filter(['OrderPlaced'])
    query = EventStoreRuby.create_query([f1, f2])

    sql, params = QueryBuilder.build_context_query(query)

    expected_sql_start = 'SELECT * FROM events WHERE '
    assert sql.start_with?(expected_sql_start), 'SQL should start with SELECT clause'
    assert_includes sql, ' OR ', 'SQL should contain OR between filters'
    assert_equal ['{UserCreated}', '{OrderPlaced}'], params, 'Params should include two arrays of event types'
  end
end 