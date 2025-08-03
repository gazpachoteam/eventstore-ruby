module Banking
  module WithdrawMoney
    module Core
      SUPPORTED_CURRENCIES = %w[USD EUR GBP].freeze
      MIN_WITHDRAW = 0.01
      MAX_WITHDRAW = 10_000

      WithdrawError = Struct.new(:type, :message)
      AccountState = Struct.new(:balance, :currency)
      WithdrawState = Struct.new(:account_state, :existing_ids)
      WithdrawSuccess = Struct.new(:success, :event, keyword_init: true) do
        def success? = success
      end
      WithdrawFailure = Struct.new(:success, :error, keyword_init: true) do
        def success? = success
      end

      module_function

      def validate(cmd)
        return WithdrawError.new('InvalidAmount', 'Withdrawal amount must be positive') if cmd[:amount].to_f <= 0
        return WithdrawError.new('InvalidAmount', "Minimum withdrawal amount is #{MIN_WITHDRAW}") if cmd[:amount] < MIN_WITHDRAW
        return WithdrawError.new('InvalidAmount', "Maximum withdrawal amount is #{MAX_WITHDRAW}") if cmd[:amount] > MAX_WITHDRAW
        if cmd[:currency] && !SUPPORTED_CURRENCIES.include?(cmd[:currency])
          return WithdrawError.new('InvalidCurrency', "Currency #{cmd[:currency]} is not supported")
        end
        nil
      end

      def fold_account_state(events, account_id)
        opening = events.find { |e| e.event_type == 'BankAccountOpened' && e.payload[:account_id] == account_id }
        return nil unless opening
        bal = opening.payload[:initial_deposit]
        currency = opening.payload[:currency]
        events.each do |e|
          case e.event_type
          when 'MoneyDeposited'
            if e.payload[:account_id] == account_id && e.payload[:currency] == currency
              bal += e.payload[:amount]
            end
          when 'MoneyWithdrawn'
            if e.payload[:account_id] == account_id && e.payload[:currency] == currency
              bal -= e.payload[:amount]
            end
          end
        end
        AccountState.new(bal, currency)
      end

      def fold_state(events, account_id)
        account = fold_account_state(events, account_id)
        ids = events.select { |e| e.event_type == 'MoneyWithdrawn' }.map { |e| e.payload[:withdrawal_id] }
        WithdrawState.new(account, ids)
      end

      def decide(cmd, state)
        if (err = validate(cmd))
          return WithdrawFailure.new(success: false, error: err)
        end
        unless state.account_state
          return WithdrawFailure.new(success: false, error: WithdrawError.new('InsufficientFunds', 'Account not found'))
        end
        if state.existing_ids.include?(cmd[:withdrawal_id])
          return WithdrawFailure.new(success: false, error: WithdrawError.new('DuplicateWithdrawal', 'Withdrawal ID already exists'))
        end
        if state.account_state.balance < cmd[:amount]
          return WithdrawFailure.new(success: false, error: WithdrawError.new('InsufficientFunds', 'Insufficient funds for withdrawal'))
        end
        event = Banking::WithdrawMoney::MoneyWithdrawnEvent.new(
          account_id: cmd[:account_id],
          amount: cmd[:amount],
          currency: cmd[:currency] || state.account_state.currency,
          withdrawal_id: cmd[:withdrawal_id]
        )
        WithdrawSuccess.new(success: true, event: event)
      end
    end
  end
end 