require 'eventstore_ruby'

module Banking
  module DepositMoney
    class MoneyDepositedEvent < EventStoreRuby::Event
      def initialize(account_id:, amount:, currency:, deposit_id:, timestamp: Time.now)
        payload = {
          account_id: account_id,
          amount: amount,
          currency: currency,
          deposit_id: deposit_id,
          timestamp: timestamp
        }
        super(event_type: 'MoneyDeposited', payload: payload)
      end

      def account_id; payload[:account_id] end
      def amount; payload[:amount] end
      def currency; payload[:currency] end
      def deposit_id; payload[:deposit_id] end
      def timestamp; payload[:timestamp] end
    end
  end
end 