require_relative 'test_helper'

class EventStreamTest < Minitest::Test
  def setup
    @stream = EventStoreRuby::EventStream.new
  end

  def test_fresh_event_stream_is_empty
    assert_equal 0, @stream.event_records.size
  end

  def test_events_appended_are_present
    @stream.append([
      EventStoreRuby::Event.new(event_type: 'test1', payload: {}),
      EventStoreRuby::Event.new(event_type: 'test2', payload: {})
    ])

    events = @stream.event_records
    assert_equal 2, events.size
    assert_equal %w[test1 test2], events.map(&:event_type)
  end

  def test_sequence_numbers_and_timestamps
    t0 = Time.now
    @stream.append([
      EventStoreRuby::Event.new(event_type: 'test1', payload: {}),
      EventStoreRuby::Event.new(event_type: 'test2', payload: {})
    ])
    ev1, ev2 = @stream.event_records
    assert_equal 1, ev1.sequence_number
    assert_equal 2, ev2.sequence_number
    assert ev2.timestamp >= ev1.timestamp
    assert ev1.timestamp >= t0
  end
end 