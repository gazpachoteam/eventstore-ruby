require 'eventstore_ruby'
require_relative 'core'
require_relative 'events'

module Banking
  module DepositMoney
    module Shell
      module_function

      def execute(event_store, command)
        filter = EventStoreRuby.create_filter(['BankAccountOpened','MoneyDeposited'], [{account_id: command[:account_id]}])
        qr = event_store.query(filter)
        state = Core.fold_state(qr.events, command[:account_id])
        result = Core.decide(command, state)
        return result unless result.success?

        begin
          event_store.append([result.event], filter, expected_max_sequence_number: qr.max_sequence_number)
          result
        rescue StandardError => e
          Core::DepositFailure.new(success: false, error: Core::DepositError.new('InvalidAmount', e.message))
        end
      end
    end
  end
end 