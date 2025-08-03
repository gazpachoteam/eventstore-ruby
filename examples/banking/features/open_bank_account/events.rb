require 'eventstore_ruby'

module Banking
  module OpenBankAccount
    class BankAccountOpenedEvent < EventStoreRuby::Event
      def initialize(account_id:, customer_name:, account_type:, initial_deposit:, currency:, opened_at: Time.now)
        payload = {
          account_id: account_id,
          customer_name: customer_name,
          account_type: account_type,
          initial_deposit: initial_deposit,
          currency: currency,
          opened_at: opened_at
        }
        super(event_type: 'BankAccountOpened', payload: payload)
      end

      # shortcut helpers
      def account_id; payload[:account_id]; end
      def customer_name; payload[:customer_name]; end
      def account_type; payload[:account_type]; end
      def initial_deposit; payload[:initial_deposit]; end
      def currency; payload[:currency]; end
      def opened_at; payload[:opened_at]; end
    end
  end
end 