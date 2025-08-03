require_relative 'test_helper'

class PostgresSchemaTest < Minitest::Test
  include EventStoreRuby
  include EventStoreRuby::Postgres

  def test_create_database_query
    assert_equal 'CREATE DATABASE "testdb"', create_database_query('testdb')
  end

  def test_change_database_in_connection_string
    conn = 'postgresql://user:pass@localhost:5432/olddb'
    expected = 'postgresql://user:pass@localhost:5432/newdb'
    assert_equal expected, change_database_in_connection_string(conn, 'newdb')
  end

  def test_get_database_name
    conn = 'postgresql://user:pass@localhost:5432/myapp'
    assert_equal 'myapp', get_database_name_from_connection_string(conn)
  end

  def test_sql_constants_present
    assert_includes CREATE_EVENTS_TABLE, 'CREATE TABLE IF NOT EXISTS events'
    assert_includes CREATE_EVENT_TYPE_INDEX, 'idx_events_type'
    assert_includes CREATE_PAYLOAD_GIN_INDEX, 'USING gin(payload)'
  end
end 