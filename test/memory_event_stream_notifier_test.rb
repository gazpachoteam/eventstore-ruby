require_relative 'test_helper'

class MemoryEventStreamNotifierTest < Minitest::Test
  def setup
    @notifier = EventStoreRuby::MemoryEventStreamNotifier.new
  end

  def teardown
    @notifier.close
  end

  def create_events(n = 1)
    (1..n).map do |i|
      EventStoreRuby::EventRecord.new(sequence_number: i, timestamp: Time.now, event_type: "Evt#{i}", payload: {val: i})
    end
  end

  def test_subscription_ids_are_unique_and_incrementing
    sub1 = @notifier.subscribe(->(_){})
    sub2 = @notifier.subscribe(->(_){})

    assert_match(/notifier-sub-\d+/, sub1.id)
    assert_match(/notifier-sub-\d+/, sub2.id)
    refute_equal sub1.id, sub2.id
    assert_equal 'notifier-sub-1', sub1.id
    assert_equal 'notifier-sub-2', sub2.id
  end

  def test_unsubscribe_removes_handler
    called = 0
    handler = ->(_events) { called += 1 }
    sub = @notifier.subscribe(handler)
    events = create_events(1)

    @notifier.notify(events)
    assert_equal 1, called

    sub.unsubscribe
    @notifier.notify(events)
    assert_equal 1, called # unchanged
  end

  def test_notify_calls_all_handlers
    called1 = []
    called2 = []
    @notifier.subscribe(->(ev){ called1.concat(ev) })
    @notifier.subscribe(->(ev){ called2.concat(ev) })

    events = create_events(2)
    @notifier.notify(events)

    assert_equal 2, called1.size
    assert_equal 2, called2.size
  end

  def test_notify_handles_empty_events
    called = false
    @notifier.subscribe(->(_){ called = true })
    @notifier.notify([])
    refute called
  end

  def test_notify_handles_async_handlers
    results = []
    async_handler = ->(ev) do
      sleep 0.01
      results << "handled-#{ev.size}"
    end
    @notifier.subscribe(async_handler)
    @notifier.notify(create_events(1))
    assert_equal ['handled-1'], results
  end

  def test_error_in_one_handler_does_not_block_others
    results = []
    bad_handler = ->(_ev) { raise 'boom' }
    good_handler = ->(ev) { results << ev.size }

    # Capture warnings
    warnings = []
    original_warn = Kernel.method(:warn)
    # suppress redefinition warning
    old_verbose = $VERBOSE; $VERBOSE = nil
    Kernel.define_singleton_method(:warn) { |msg| warnings << msg }
    $VERBOSE = old_verbose

    @notifier.subscribe(bad_handler)
    @notifier.subscribe(good_handler)

    @notifier.notify(create_events(1))
    assert_equal [1], results
    assert warnings.any? { |m| m.include?('Error notifying subscriber') }
  ensure
    old_verbose = $VERBOSE; $VERBOSE = nil
    Kernel.define_singleton_method(:warn, original_warn)
    $VERBOSE = old_verbose
  end
end 