require_relative 'test_helper'

class PostgresInsertBuilderTest < Minitest::Test
  include EventStoreRuby
  include EventStoreRuby::Postgres

  def test_basic_insert_query
    filter = EventStoreRuby.create_filter(['AccountCreated'])
    sql, params = InsertBuilder.build_cte_insert_query(filter, 5)
    expected = <<~SQL.strip
      WITH context AS (
        SELECT MAX(sequence_number) AS max_seq
        FROM events
        WHERE (event_type = ANY($1::text[]))
      )
      INSERT INTO events (event_type, payload)
      SELECT unnest($2::text[]), unnest($3::jsonb[])
      FROM context
      WHERE COALESCE(max_seq, 0) = 5
      RETURNING *
    SQL
    assert_equal expected, sql.strip
    assert_equal ['{AccountCreated}'], params
  end

  def test_insert_query_with_predicates
    filter = EventStoreRuby.create_filter(['AccountCreated'], [{accountId: '123'}])
    sql, params = InsertBuilder.build_cte_insert_query(filter, 10)
    assert_includes sql, 'WHERE (event_type = ANY($1::text[]) AND (payload @> $2))'
    assert_includes sql, 'WHERE COALESCE(max_seq, 0) = 10'
    assert_equal ['{AccountCreated}', {accountId: '123'}.to_json], params
  end

  def test_insert_query_multiple_predicates
    filter = EventStoreRuby.create_filter(['AccountCreated'], [{status: 'active'}, {status: 'pending'}])
    sql, params = InsertBuilder.build_cte_insert_query(filter, 0)
    assert_includes sql, '(payload @> $2 OR payload @> $3)'
    assert_equal ['{AccountCreated}', {status: 'active'}.to_json, {status: 'pending'}.to_json], params
  end
end 