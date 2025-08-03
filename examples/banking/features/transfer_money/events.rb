require 'eventstore_ruby'

module Banking
  module TransferMoney
    class MoneyTransferredEvent < EventStoreRuby::Event
      def initialize(from_account_id:, to_account_id:, amount:, currency:, transfer_id:, timestamp: Time.now)
        payload = {
          from_account_id: from_account_id,
          to_account_id: to_account_id,
          amount: amount,
          currency: currency,
          transfer_id: transfer_id,
          timestamp: timestamp
        }
        super(event_type: 'MoneyTransferred', payload: payload)
      end

      def from_account_id; payload[:from_account_id]; end
      def to_account_id; payload[:to_account_id]; end
      def amount; payload[:amount]; end
      def currency; payload[:currency]; end
      def transfer_id; payload[:transfer_id]; end
      def timestamp; payload[:timestamp]; end
    end
  end
end 