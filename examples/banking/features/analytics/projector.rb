require 'pg'
require 'date'
require_relative 'types'

module Banking
  module Analytics
    module Projector
      TABLE_SQL = <<~SQL.freeze
        CREATE TABLE IF NOT EXISTS account_openings_analytics (
          year INTEGER NOT NULL,
          month INTEGER NOT NULL,
          account_openings INTEGER NOT NULL DEFAULT 0,
          total_accounts INTEGER NOT NULL DEFAULT 0,
          PRIMARY KEY(year, month)
        );
      SQL

      module_function

      def create_table(conn_str)
        PG.connect(conn_str) { |c| c.exec(TABLE_SQL) }
      end

      def process_event(conn_str, event)
        return unless event.event_type == 'BankAccountOpened'
        ts = event.payload[:opened_at] || event.payload['opened_at'] || Time.now
        ts = Time.parse(ts.to_s) unless ts.is_a?(Time)
        y = ts.year
        m = ts.month
        PG.connect(conn_str) do |conn|
          conn.exec_params(
            <<~SQL, [y, m]
              INSERT INTO account_openings_analytics(year, month, account_openings, total_accounts)
              VALUES ($1,$2,1,1)
              ON CONFLICT (year, month) DO UPDATE
              SET account_openings = account_openings_analytics.account_openings + 1,
                  total_accounts = account_openings_analytics.total_accounts + 1;
            SQL
          )
        end
      end

      def query(conn_str, months: 12)
        rows = []
        PG.connect(conn_str) do |conn|
          rows = conn.exec_params(
            'SELECT year, month, account_openings, total_accounts FROM account_openings_analytics ORDER BY year DESC, month DESC LIMIT $1',
            [months]
          )
        end
        stats = rows.map do |r|
          ym = Date.new(r['year'].to_i, r['month'].to_i, 1)
          Banking::Analytics::MonthlyStat.new(
            year: ym.year,
            month_name: ym.strftime('%B'),
            account_openings: r['account_openings'].to_i,
            total_accounts: r['total_accounts'].to_i
          )
        end
        Banking::Analytics::Result.new(monthly_stats: stats)
      end

      # Rebuild analytics projection from scratch similar to TS implementation
      def rebuild(event_store, conn_str)
        PG.connect(conn_str) { |c| c.exec('DELETE FROM account_openings_analytics') }
        puts '🗑️  Cleared existing analytics projections'

        filter = EventStoreRuby.create_filter(['BankAccountOpened'])
        events = event_store.query(filter).events
        puts "📥 Found #{events.size} BankAccountOpened events to replay"

        events.each { |e| process_event(conn_str, e) }

        puts '✅ Analytics projections rebuilt successfully'
      end
    end
  end
end 