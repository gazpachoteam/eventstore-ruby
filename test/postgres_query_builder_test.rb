require_relative 'test_helper'

class PostgresQueryBuilderTest < Minitest::Test
  include EventStoreRuby
  include EventStoreRuby::Postgres

  def test_build_context_query_basic
    filter = EventStoreRuby.create_filter(%w[AccountCreated AccountUpdated])
    sql, params = QueryBuilder.build_context_query(filter)
    assert_equal 'SELECT * FROM events WHERE (event_type = ANY($1::text[])) ORDER BY sequence_number ASC', sql
    assert_equal ['{AccountCreated,AccountUpdated}'], params
  end

  def test_build_context_query_with_payload
    filter = EventStoreRuby.create_filter(['AccountCreated'], [{accountId: '123', active: true}])
    sql, params = QueryBuilder.build_context_query(filter)

    expected_sql = 'SELECT * FROM events WHERE (event_type = ANY($1::text[]) AND (payload @> $2)) ORDER BY sequence_number ASC'
    assert_equal expected_sql, sql
    assert_equal ['{AccountCreated}', {accountId: '123', active: true}.to_json], params
  end

  def test_build_context_query_multiple_predicate_options
    filter = EventStoreRuby.create_filter(['AccountCreated'], [{status: 'active'}, {status: 'pending'}])
    sql, params = QueryBuilder.build_context_query(filter)

    assert_includes sql, '(payload @> $2 OR payload @> $3)'
    assert_equal ['{AccountCreated}', {status: 'active'}.to_json, {status: 'pending'}.to_json], params
  end

  def test_build_context_version_query
    filter = EventStoreRuby.create_filter(['AccountCreated'], [{accountId: '123'}])
    sql, params = QueryBuilder.build_context_version_query(filter)
    assert_equal '(event_type = ANY($1::text[]) AND (payload @> $2))', sql
    assert_equal ['{AccountCreated}', {accountId: '123'}.to_json], params
  end
end 