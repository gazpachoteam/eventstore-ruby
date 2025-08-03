module Banking
  module DepositMoney
    module Core
      SUPPORTED_CURRENCIES = %w[USD EUR GBP].freeze
      MIN_DEPOSIT = 0.01
      MAX_DEPOSIT = 1_000_000

      DepositError = Struct.new(:type, :message)
      DepositState = Struct.new(:account_currency, :existing_ids)
      DepositSuccess = Struct.new(:success, :event, keyword_init: true) do
        def success? = success
      end
      DepositFailure = Struct.new(:success, :error, keyword_init: true) do
        def success? = success
      end

      module_function

      def validate(cmd)
        return DepositError.new('InvalidAmount', 'Deposit amount must be positive') if cmd[:amount].to_f <= 0
        return DepositError.new('InvalidAmount', "Minimum deposit amount is #{MIN_DEPOSIT}") if cmd[:amount] < MIN_DEPOSIT
        return DepositError.new('InvalidAmount', "Maximum deposit amount is #{MAX_DEPOSIT}") if cmd[:amount] > MAX_DEPOSIT
        if cmd[:currency] && !SUPPORTED_CURRENCIES.include?(cmd[:currency])
          return DepositError.new('InvalidCurrency', "Currency #{cmd[:currency]} is not supported")
        end
        nil
      end

      def fold_state(events, account_id)
        opening = events.find { |e| e.event_type == 'BankAccountOpened' && (e.payload[:account_id]||e.payload['account_id']) == account_id }
        currency = opening ? (opening.payload[:currency] || opening.payload['currency']) : nil
        ids = events.select { |e| e.event_type == 'MoneyDeposited' && (e.payload[:account_id]||e.payload['account_id']) == account_id }
                   .map { |e| e.payload[:deposit_id] || e.payload['deposit_id'] }
        DepositState.new(currency, ids)
      end

      def decide(cmd, state)
        if (err = validate(cmd))
          return DepositFailure.new(success: false, error: err)
        end

        unless state.account_currency
          return DepositFailure.new(success: false, error: DepositError.new('InvalidAmount', 'Account not found'))
        end

        if state.existing_ids.include?(cmd[:deposit_id])
          return DepositFailure.new(success: false, error: DepositError.new('DuplicateDeposit', 'Deposit ID already exists'))
        end

        event = Banking::DepositMoney::MoneyDepositedEvent.new(
          account_id: cmd[:account_id],
          amount: cmd[:amount],
          currency: cmd[:currency] || state.account_currency,
          deposit_id: cmd[:deposit_id]
        )
        DepositSuccess.new(success: true, event: event)
      end
    end # Core
  end
end 