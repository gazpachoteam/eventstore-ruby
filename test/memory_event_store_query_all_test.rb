require_relative 'test_helper'

class MemoryEventStoreQueryAllTest < Minitest::Test
  include EventStoreRuby

  def test_query_all_returns_all_events
    store = MemoryEventStore.new
    events = [
      Event.new(event_type: 'A', payload: {}),
      Event.new(event_type: 'B', payload: {})
    ]
    store.append(events)

    result = store.query_all
    assert_equal 2, result.events.size
    assert_equal ['A', 'B'], result.events.map(&:event_type)
  end
end 