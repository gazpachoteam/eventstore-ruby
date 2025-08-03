require_relative 'test_helper'

class PostgresSubscribeTest < Minitest::Test
  include EventStoreRuby

  # Fake PG connection/result so we can test without a real database
  class FakeResult
    def initialize(rows)
      @rows = rows
    end

    def map(&block)
      @rows.map(&block)
    end

    def ntuples
      @rows.length
    end

    def [](idx)
      @rows[idx]
    end
  end

  class FakeConn
    attr_reader :executed_sql

    def exec_params(sql, params = [])
      @executed_sql = sql
      # Return a single row mimicking inserted event
      FakeResult.new([
        {
          'event_type' => 'TestEvent',
          'sequence_number' => '1',
          'occurred_at' => Time.now,
          'payload' => { foo: 'bar' }.to_json
        }
      ])
    end

    # For compatibility with PostgresEventStore#create_table_and_indexes
    def exec(_sql); end

    def close; end
  end

  def test_subscribe_receives_inserted_events
    fake_conn = FakeConn.new

    # Override PG.connect so the event store uses our fake connection
    original_connect = PG.method(:connect)
    old_verbose = $VERBOSE; $VERBOSE = nil
    PG.define_singleton_method(:connect) { |*| fake_conn }
    $VERBOSE = old_verbose
    begin
      store = EventStoreRuby::PostgresEventStore.new(connection_string: 'postgres://user:pass@localhost/db')

      received = nil
      store.subscribe do |events|
        received = events
      end

      ev = Event.new(event_type: 'TestEvent', payload: { foo: 'bar' })
      store.append([ev])

      assert received, 'Subscriber did not receive any events'
      assert_equal 1, received.size
      assert_equal 'TestEvent', received.first.event_type
      assert_equal 'bar', received.first.payload[:foo]

      store.close
    ensure
      # restore original PG.connect
      old_verbose = $VERBOSE; $VERBOSE = nil
      PG.define_singleton_method(:connect, original_connect)
      $VERBOSE = old_verbose
    end
  end
end 