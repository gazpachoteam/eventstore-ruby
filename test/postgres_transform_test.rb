require_relative 'test_helper'
require 'json'

class PostgresTransformTest < Minitest::Test
  include EventStoreRuby
  include EventStoreRuby::Postgres

  def test_deserialize_event_with_json_string
    row = {
      'event_type' => 'UserCreated',
      'sequence_number' => '123',
      'occurred_at' => '2023-01-01T00:00:00Z',
      'payload' => { 'data' => 'test', 'userId' => '456' }.to_json
    }
    ev = Transform.deserialize_event(row)
    assert_equal 'UserCreated', ev.event_type
    assert_equal 123, ev.sequence_number
    assert_equal 'test', ev.payload[:data]
  end

  def test_deserialize_event_with_parsed_payload
    row = {
      'event_type' => 'UserCreated',
      'sequence_number' => '123',
      'occurred_at' => '2023-01-01T00:00:00Z',
      'payload' => {'data' => 'test'}
    }
    ev = Transform.deserialize_event(row)
    assert_equal 'test', ev.payload[:data]
  end

  def test_map_records_to_events
    rows = [
      {'event_type' => 'A', 'sequence_number' => '1', 'occurred_at' => Time.now, 'payload' => {'d' => 1}},
      {'event_type' => 'B', 'sequence_number' => '2', 'occurred_at' => Time.now, 'payload' => {'d' => 2}}
    ]
    events = Transform.map_records_to_events(rows)
    assert_equal 2, events.size
    assert_equal 'A', events[0].event_type
    assert_equal 'B', events[1].event_type
  end

  def test_extract_max_sequence_number
    rows = [ {'sequence_number' => '1'}, {'sequence_number' => '5'}, {'sequence_number' => '10'} ]
    max = Transform.extract_max_sequence_number(rows)
    assert_equal 10, max

    assert_equal 0, Transform.extract_max_sequence_number([])
  end

  def test_prepare_insert_params
    events = [
      EventStoreRuby::Event.new(event_type: 'A', payload: {x: 1}),
      EventStoreRuby::Event.new(event_type: 'B', payload: {x: 2})
    ]
    params = Transform.prepare_insert_params(events, ['ctx'])
    expected = ['ctx', '{A,B}', "{\"{\\\"x\\\":1}\",\"{\\\"x\\\":2}\"}"]
    assert_equal expected, params
  end
end 