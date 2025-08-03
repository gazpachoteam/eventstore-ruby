require 'eventstore_ruby'

module Banking
  module GetAccount
    module Shell
      module_function

      def execute(event_store, account_id)
        filter = EventStoreRuby.create_filter(
          ['BankAccountOpened','MoneyDeposited','MoneyWithdrawn','MoneyTransferred'],
          [ {account_id: account_id}, {from_account_id: account_id}, {to_account_id: account_id} ]
        )
        qr = event_store.query(filter)
        events = qr.events
        opening = events.find { |e| e.event_type == 'BankAccountOpened' }
        return nil unless opening

        balance = opening.payload[:initial_deposit]
        currency = opening.payload[:currency]

        events.each do |e|
          case e.event_type
          when 'MoneyDeposited'
            balance += e.payload[:amount] if e.payload[:currency] == currency
          when 'MoneyWithdrawn'
            balance -= e.payload[:amount] if e.payload[:currency] == currency
          when 'MoneyTransferred'
            if e.payload[:currency] == currency
              if e.payload[:from_account_id] == account_id
                balance -= e.payload[:amount]
              elsif e.payload[:to_account_id] == account_id
                balance += e.payload[:amount]
              end
            end
          end
        end

        {
          account_id: opening.payload[:account_id],
          customer_name: opening.payload[:customer_name],
          account_type: opening.payload[:account_type],
          balance: balance,
          currency: currency,
          opened_at: opening.payload[:opened_at]
        }
      end
    end
  end
end 