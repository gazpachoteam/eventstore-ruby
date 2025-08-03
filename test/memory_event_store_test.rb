require_relative 'test_helper'

class MemoryEventStoreTest < Minitest::Test
  def setup
    @store = EventStoreRuby::MemoryEventStore.new
  end

  def test_append_and_query_simple
    @store.append([
      EventStoreRuby::Event.new(event_type: 'test1', payload: {}),
      EventStoreRuby::Event.new(event_type: 'test2', payload: {})
    ])
    result = @store.query(EventStoreRuby.create_filter(['test2']))
    assert_equal 1, result.events.size
    assert_equal 'test2', result.events.first.event_type
    assert_equal 2, result.events.first.sequence_number

    @store.append([
      EventStoreRuby::Event.new(event_type: 'test3', payload: {}),
      EventStoreRuby::Event.new(event_type: 'test2', payload: {})
    ])
    result = @store.query(EventStoreRuby.create_filter(['test2']))
    seqs = result.events.map(&:sequence_number)
    assert_equal [2, 4], seqs
  end

  def test_conditional_append_conflict
    @store.append([
      EventStoreRuby::Event.new(event_type: 'test1', payload: {id: 1}),
      EventStoreRuby::Event.new(event_type: 'test2', payload: {})
    ])

    test1_filter = EventStoreRuby.create_filter(['test1'])
    result_test1 = @store.query(test1_filter)

    # No conflict
    @store.append([EventStoreRuby::Event.new(event_type: 'test3', payload: {})], test1_filter, expected_max_sequence_number: result_test1.max_sequence_number)

    # Add another event to create conflict
    @store.append([EventStoreRuby::Event.new(event_type: 'test1', payload: {id: 2})])

    assert_raises RuntimeError do
      @store.append([
        EventStoreRuby::Event.new(event_type: 'test4', payload: {})
      ], test1_filter, expected_max_sequence_number: result_test1.max_sequence_number)
    end
  end

  def test_subscription_notification
    received = []
    sub = @store.subscribe do |events|
      received = events
    end

    @store.append([
      EventStoreRuby::Event.new(event_type: 'test1', payload: {}),
      EventStoreRuby::Event.new(event_type: 'test2', payload: {})
    ])

    # Ensure async notifier finished
    sleep 0.1
    assert_equal 2, received.size
    assert_equal %w[test1 test2], received.map(&:event_type)
    assert_equal [1, 2], received.map(&:sequence_number)

    sub.unsubscribe
  end

  def test_query_is_blocked_by_append
    results = []
    t_append = Thread.new do
      @store.append([EventStoreRuby::Event.new(event_type: 'test', payload: {})])
      results << 'append-done'
    end

    # Start query immediately - it should run only after append completes because of write lock
    t_query = Thread.new do
      @store.query
      results << 'query-done'
    end

    [t_append, t_query].each(&:join)
    assert_equal ['append-done', 'query-done'], results
  end
end 