module EventStoreRuby
  module Postgres
    module InsertBuilder
      module_function

      # Returns [sql, params]
      def build_cte_insert_query(filter, expected_max_seq)
        version_sql, version_params = QueryBuilder.build_context_version_query(filter)
        context_param_count = version_params.length
        event_types_param = context_param_count + 1
        payloads_param = context_param_count + 2

        sql = <<~SQL
          WITH context AS (
            SELECT MAX(sequence_number) AS max_seq
            FROM events
            WHERE #{version_sql}
          )
          INSERT INTO events (event_type, payload)
          SELECT unnest($#{event_types_param}::text[]), unnest($#{payloads_param}::jsonb[])
          FROM context
          WHERE COALESCE(max_seq, 0) = #{expected_max_seq}
          RETURNING *
        SQL

        [sql, version_params]
      end
    end
  end
end 