require 'json'

module EventStoreRuby
  module Postgres
    module Transform
      module_function

      def deserialize_event(row)
        raw_payload = row['payload'].is_a?(String) ? JSON.parse(row['payload']) : row['payload']
        normalized = deep_snake_symbolize(raw_payload)
        EventRecord.new(
          sequence_number: row['sequence_number'].to_i,
          timestamp: row['occurred_at'],
          event_type: row['event_type'],
          payload: normalized
        )
      end

      # Recursively convert hash keys from camelCase / PascalCase strings to snake_case symbols
      def deep_snake_symbolize(obj)
        case obj
        when Array
          obj.map { |v| deep_snake_symbolize(v) }
        when Hash
          obj.each_with_object({}) do |(k, v), h|
            snake = k.to_s.gsub(/([a-z\d])([A-Z])/, '\1_\2').downcase.to_sym
            h[snake] = deep_snake_symbolize(v)
          end
        else
          obj
        end
      end

      def map_records_to_events(result)
        result.map { |row| deserialize_event(row) }
      end

      def extract_max_sequence_number(result)
        return 0 if result.nil?

        if result.respond_to?(:ntuples)
          return 0 if result.ntuples.zero?
          last_row = result[result.ntuples - 1]
          return last_row['sequence_number'].to_i
        elsif result.is_a?(Array)
          return 0 if result.empty?
          return result.last['sequence_number'].to_i
        else
          0
        end
      end

      def prepare_insert_params(events, context_params)
        event_types_arr = []
        payload_strings = []
        events.each do |event|
          event_types_arr << event.event_type
          payload_strings << event.payload.to_json
        end

        evtypes_literal = '{' + event_types_arr.map { |s| s.gsub('"', '""') }.join(',') + '}'
        payload_literal = '{' + payload_strings.map { |j| '"' + j.gsub('"','\"').gsub('\\','\\\\') + '"' }.join(',') + '}'
        context_params + [evtypes_literal, payload_literal]
      end
    end
  end
end 