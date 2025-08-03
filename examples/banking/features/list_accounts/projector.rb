require 'pg'
require_relative 'types'
require 'eventstore_ruby'

module Banking
  module ListAccounts
    module Projector
      TABLE_SQL = <<~SQL.freeze
        CREATE TABLE IF NOT EXISTS account_projection (
          account_id   UUID PRIMARY KEY,
          customer_name TEXT NOT NULL,
          account_type  TEXT NOT NULL,
          balance       NUMERIC NOT NULL,
          currency      TEXT NOT NULL,
          opened_at     TIMESTAMPTZ NOT NULL,
          last_updated_at TIMESTAMPTZ NOT NULL
        );
      SQL

      module_function

      def create_table(conn_str)
        PG.connect(conn_str) do |conn|
          conn.exec(TABLE_SQL)
        end
      end

      # Process BankAccountOpenedEvent and deposit/withdraw events later.
      def process_event(conn_str, event)
        case event.event_type
        when 'BankAccountOpened'
          insert_account(conn_str, event)
        when 'MoneyDeposited'
          delta(conn_str, event, +1)
        when 'MoneyWithdrawn'
          delta(conn_str, event, -1)
        when 'MoneyTransferred'
          delta_transfer(conn_str, event)
        else
          # ignore other events for now
        end
      end

      def insert_account(conn_str, event)
        payload = event.payload
        # indifferent access
        acc_id        = payload[:account_id] || payload['account_id']
        customer_name = payload[:customer_name] || payload['customer_name']
        acc_type      = payload[:account_type] || payload['account_type']
        init_deposit  = payload[:initial_deposit] || payload['initial_deposit']
        currency      = payload[:currency] || payload['currency']
        opened_at     = payload[:opened_at] || payload['opened_at']
        PG.connect(conn_str) do |conn|
          conn.exec_params(
            'INSERT INTO account_projection (account_id, customer_name, account_type, balance, currency, opened_at, last_updated_at) VALUES ($1,$2,$3,$4,$5,$6,$6) ON CONFLICT (account_id) DO NOTHING',
            [acc_id, customer_name, acc_type, init_deposit, currency, opened_at]
          )
        end
      end

      def delta(conn_str, event, sign)
        payload = event.payload
        acc_id = payload[:account_id] || payload['account_id']
        amount = payload[:amount] || payload['amount']
        change = amount.to_f * sign
        PG.connect(conn_str) do |conn|
          conn.exec_params(
            'UPDATE account_projection SET balance = balance + $1, last_updated_at = NOW() WHERE account_id = $2',
            [change, acc_id]
          )
        end
      end

      def delta_transfer(conn_str, event)
        payload = event.payload
        from_id = payload[:from_account_id] || payload['from_account_id']
        to_id   = payload[:to_account_id] || payload['to_account_id']
        amount  = payload[:amount] || payload['amount']
        PG.connect(conn_str) do |conn|
          conn.exec_params('UPDATE account_projection SET balance = balance - $1, last_updated_at = NOW() WHERE account_id = $2',[amount, from_id])
          conn.exec_params('UPDATE account_projection SET balance = balance + $1, last_updated_at = NOW() WHERE account_id = $2',[amount, to_id])
        end
      end

      # Rebuild projection from scratch
      def rebuild(event_store, conn_str)
        PG.connect(conn_str) { |c| c.exec('DELETE FROM account_projection') }
        puts '🗑️  Cleared existing account projections'

        filter = EventStoreRuby.create_filter(['BankAccountOpened','MoneyDeposited','MoneyWithdrawn','MoneyTransferred'])
        events = event_store.query(filter).events
        puts "📥 Found #{events.size} events to replay"

        events.each { |e| process_event(conn_str, e) }

        puts '✅ Account projections rebuilt successfully'
      end
    end # module Projector
  end
end 