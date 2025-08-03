require_relative 'test_helper'

class QueryProcessorTest < Minitest::Test
  def setup
    @event_stream = EventStoreRuby::EventStream.new
  end

  def append(events)
    @event_stream.append(events.map do |hash|
      EventStoreRuby::Event.new(event_type: hash[:event_type], payload: hash[:payload])
    end)
  end

  def process(filter)
    EventStoreRuby::QueryProcessor.process(@event_stream.event_records, filter)
  end

  def test_no_records_returns_empty
    filter = EventStoreRuby.create_filter(['test1'])
    assert_equal 0, process(filter).size
  end

  def test_filter_by_single_event_type
    append([
      {event_type: 'test1', payload: {id: 1}},
      {event_type: 'test2', payload: {}},
      {event_type: 'test3', payload: {}},
      {event_type: 'test1', payload: {id: 2}}
    ])
    filter = EventStoreRuby.create_filter(['test1'])
    res = process(filter)
    assert_equal 2, res.size
    assert_equal 1, res[0].payload[:id]
    assert_equal 2, res[1].payload[:id]
  end

  def test_filter_by_multiple_event_types
    append([
      {event_type: 'test1', payload: {id: 1}},
      {event_type: 'test2', payload: {}},
      {event_type: 'test3', payload: {id: 3}},
      {event_type: 'test1', payload: {id: 2}}
    ])
    filter = EventStoreRuby.create_filter(%w[test1 test3])
    res = process(filter)
    assert_equal [
      ['test1', 1],
      ['test3', 3],
      ['test1', 2]
    ], res.map { |e| [e.event_type, e.payload[:id]] }
  end

  def test_filter_by_event_type_and_simple_payload
    append([
      {event_type: 'test1', payload: {id: 1}},
      {event_type: 'test2', payload: {}},
      {event_type: 'test1', payload: {id: 2}}
    ])
    filter = EventStoreRuby.create_filter(['test1'], [{id: 2}])
    res = process(filter)
    assert_equal 1, res.size
    assert_equal 2, res[0].payload[:id]
  end

  def test_filter_by_event_type_and_nested_payload_multiple_predicates
    append([
      {event_type: 'test1', payload: {id: 1, contact: {address: {zip: '1234'}}}},
      {event_type: 'test2', payload: {}},
      {event_type: 'test1', payload: {id: 2, contact: {address: {zip: '2777'}}}}
    ])
    filter = EventStoreRuby.create_filter(['test1'], [
      {contact: {address: {zip: '2777'}}},
      {contact: {address: {zip: '1234'}}}
    ])
    res = process(filter)
    ids = res.map { |e| e.payload[:id] }
    assert_equal [1, 2], ids.sort
  end
end 