require 'securerandom'
require 'eventstore_ruby'
require_relative 'core'
require_relative 'events'

module Banking
  module OpenBankAccount
    module Shell
      module_function

      def execute(event_store, command)
        account_id = SecureRandom.uuid

        filter = EventStoreRuby.create_filter(['BankAccountOpened'])
        query_result = event_store.query(filter)
        state = Core.fold_state(query_result.events)

        result = Core.decide(command, account_id, state)
        return result unless result.success?

        begin
          # Wrap to generic Event object already done
          event_store.append([result.event], filter, expected_max_sequence_number: query_result.max_sequence_number)
          result
        rescue StandardError => e
          Core::OpenAccountFailure.new(success: false, error: Core::OpenAccountError.new('PersistenceError', e.message))
        end
      end
    end
  end
end 