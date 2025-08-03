require 'eventstore_ruby'

module Banking
  module WithdrawMoney
    class MoneyWithdrawnEvent < EventStoreRuby::Event
      def initialize(account_id:, amount:, currency:, withdrawal_id:, timestamp: Time.now)
        payload = {
          account_id: account_id,
          amount: amount,
          currency: currency,
          withdrawal_id: withdrawal_id,
          timestamp: timestamp
        }
        super(event_type: 'MoneyWithdrawn', payload: payload)
      end

      def account_id; payload[:account_id] end
      def amount; payload[:amount] end
      def currency; payload[:currency] end
      def withdrawal_id; payload[:withdrawal_id] end
      def timestamp; payload[:timestamp] end
    end
  end
end 