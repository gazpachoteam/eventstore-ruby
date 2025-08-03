require 'eventstore_ruby'
require_relative 'core'
require_relative 'events'

module Banking
  module TransferMoney
    module Shell
      module_function

      def execute(event_store, command)
        filter = EventStoreRuby.create_filter(
          ['BankAccountOpened','MoneyDeposited','MoneyWithdrawn','MoneyTransferred'],
          [{account_id: command[:from_account_id]}, {account_id: command[:to_account_id]}]
        )
        qr = event_store.query(filter)
        state = Core.fold_state(qr.events, command[:from_account_id], command[:to_account_id])
        result = Core.decide(command, state)
        return result unless result.success?
        begin
          event_store.append([result.event], filter, expected_max_sequence_number: qr.max_sequence_number)
          result
        rescue StandardError => e
          Core::Failure.new(success:false, error: Core::Error.new('Persistence', e.message))
        end
      end
    end
  end
end 