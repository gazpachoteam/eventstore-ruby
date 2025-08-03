module EventStoreRuby
  require_relative 'eventstore_ruby/version'
  require_relative 'eventstore_ruby/event'
  require_relative 'eventstore_ruby/event_query'
  require_relative 'eventstore_ruby/event_filter'
  require_relative 'eventstore_ruby/query_result'
  require_relative 'eventstore_ruby/filter'
  require_relative 'eventstore_ruby/query_processor'
  require_relative 'eventstore_ruby/read_write_lock_fifo'
  require_relative 'eventstore_ruby/event_stream'
  require_relative 'eventstore_ruby/event_subscription'
  require_relative 'eventstore_ruby/memory_event_stream_notifier'
  require_relative 'eventstore_ruby/memory_event_store'
  require_relative 'eventstore_ruby/postgres/schema'
  require_relative 'eventstore_ruby/postgres/query'
  require_relative 'eventstore_ruby/postgres/insert'
  require_relative 'eventstore_ruby/postgres/transform'
  require_relative 'eventstore_ruby/postgres_event_store'

  # Additional requires will be added here as we port more classes.
end 