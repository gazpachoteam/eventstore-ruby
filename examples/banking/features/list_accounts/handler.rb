require 'time'
require 'pg'
require_relative 'types'

module Banking
  module ListAccounts
    module Handler
      module_function

      def call(conn_str)
        accounts = []
        PG.connect(conn_str) do |conn|
          res = conn.exec('SELECT * FROM account_projection ORDER BY opened_at')
          res.each do |row|
            accounts << Account.new(
              account_id: row['account_id'],
              customer_name: row['customer_name'],
              account_type: row['account_type'],
              balance: row['balance'].to_f,
              currency: row['currency'],
              opened_at: Time.parse(row['opened_at']),
              last_updated_at: Time.parse(row['last_updated_at'])
            )
          end
        end
        QueryResult.new(accounts: accounts, total_count: accounts.size)
      end
    end
  end
end 