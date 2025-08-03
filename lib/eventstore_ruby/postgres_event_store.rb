require 'pg'
require 'uri'
require 'json'

module EventStoreRuby
  # Postgres-backed EventStore implementation.
  class PostgresEventStore
    NON_EXISTENT_EVENT_TYPE = "__NON_EXISTENT__#{rand(36**8).to_s(36)}".freeze

    Options = Struct.new(:connection_string, :notifier, keyword_init: true)

    def initialize(options = {})
      opts = Options.new(options)
      conn_str = opts.connection_string || ENV['DATABASE_URL']
      raise 'eventstore-stores-postgres-err02: Connection string missing. DATABASE_URL environment variable not set.' unless conn_str

      @database_name = Postgres.get_database_name_from_connection_string(conn_str)
      raise "eventstore-stores-postgres-err03: Database name not found. Invalid connection string: #{conn_str}" unless @database_name

      @conn_str = conn_str
      @notifier = opts.notifier || MemoryEventStreamNotifier.new
      @conn = PG.connect(conn_str)
    end

    # Returns QueryResult
    def query(filter)
      sql, params = Postgres::QueryBuilder.build_context_query(filter)
      result = @conn.exec_params(sql, params)
      QueryResult.new(
        events: Postgres::Transform.map_records_to_events(result),
        max_sequence_number: Postgres::Transform.extract_max_sequence_number(result)
      )
    end

    def subscribe(&handle)
      @notifier.subscribe(handle)
    end

    def append(events, filter = nil, expected_max_sequence_number: nil)
      return if events.empty?

      # Normalize the +filter+ to always be an EventQuery so the SQL helpers
      # can work consistently. The TypeScript original expects an EventQuery
      # (logical OR combination of EventFilter objects).

      if filter.nil?
        # No filter supplied – treat this as an "append to empty stream" use
        # case.  Create a dummy filter that can never match so the CTE INSERT
        # only succeeds when the table is still empty (max_seq = 0).
        dummy_filter = EventStoreRuby.create_filter([NON_EXISTENT_EVENT_TYPE])
        filter = EventStoreRuby.create_query([dummy_filter])
        expected_max_sequence_number = 0
      elsif filter.is_a?(EventFilter)
        # Wrap single EventFilter in an EventQuery for uniform handling
        filter = EventStoreRuby.create_query([filter])
      end

      # At this point +filter+ is guaranteed to be an EventQuery with at least
      # one inner EventFilter, so no further guard needed.

      raise 'eventstore-stores-postgres-err04: Expected max sequence number is required when a filter is provided!' if expected_max_sequence_number.nil?

      cte_sql, context_params = Postgres::InsertBuilder.build_cte_insert_query(filter, expected_max_sequence_number)
      params = Postgres::Transform.prepare_insert_params(events, context_params)

      result = @conn.exec_params(cte_sql, params)
      if result.ntuples.zero?
        raise 'eventstore-stores-postgres-err05: Context changed: events were modified between query() and append()'
      end

      inserted_events = Postgres::Transform.map_records_to_events(result)
      @notifier.notify(inserted_events)
    end

    # Creates the database (if possible) and tables/indexes
    def initialize_database
      create_database
      create_table_and_indexes
    end

    def close
      @notifier.close
      @conn.close
    end

    private

    def create_database
      # Connect to postgres default db to create target database
      admin_conn_str = Postgres.change_database_in_connection_string(@conn_str, 'postgres')
      admin_conn = PG.connect(admin_conn_str)
      begin
        admin_conn.exec(Postgres.create_database_query(@database_name))
        puts "Database created: #{@database_name}"
      rescue PG::DuplicateDatabase
        puts "eventstore-stores-postgres-err06: Database already exists: #{@database_name}"
      ensure
        admin_conn.close
      end
    end

    def create_table_and_indexes
      [Postgres::CREATE_EVENTS_TABLE,
       Postgres::CREATE_EVENT_TYPE_INDEX,
       Postgres::CREATE_OCCURRED_AT_INDEX,
       Postgres::CREATE_PAYLOAD_GIN_INDEX].each do |sql|
        @conn.exec(sql)
      end
    end
  end
end 