module Banking
  module TransferMoney
    module Core
      SUPPORTED_CURRENCIES = %w[USD EUR GBP].freeze
      MIN_AMOUNT = 0.01
      MAX_AMOUNT = 10_000

      Error = Struct.new(:type, :message)
      AccountState = Struct.new(:balance, :currency)
      TransferState = Struct.new(:from_account, :to_account, :existing_ids)
      Success = Struct.new(:success, :event, keyword_init: true) do
        def success? = success
      end
      Failure = Struct.new(:success, :error, keyword_init: true) do
        def success? = success
      end

      module_function

      def validate(cmd)
        return Error.new('InvalidAmount', 'Amount must be positive') if cmd[:amount].to_f <= 0
        return Error.new('InvalidAmount', "Minimum amount is #{MIN_AMOUNT}") if cmd[:amount] < MIN_AMOUNT
        return Error.new('InvalidAmount', "Maximum amount is #{MAX_AMOUNT}") if cmd[:amount] > MAX_AMOUNT
        if cmd[:currency] && !SUPPORTED_CURRENCIES.include?(cmd[:currency])
          return Error.new('InvalidCurrency', "Currency #{cmd[:currency]} is not supported")
        end
        nil
      end

      def fold_account(events, account_id)
        opening = events.find { |e| e.event_type=='BankAccountOpened' && e.payload[:account_id]==account_id }
        return nil unless opening
        bal = opening.payload[:initial_deposit]
        currency = opening.payload[:currency]
        events.each do |e|
          case e.event_type
          when 'MoneyDeposited'
            bal += e.payload[:amount] if e.payload[:account_id]==account_id && e.payload[:currency]==currency
          when 'MoneyWithdrawn'
            bal -= e.payload[:amount] if e.payload[:account_id]==account_id && e.payload[:currency]==currency
          when 'MoneyTransferred'
            if e.payload[:currency]==currency
              if e.payload[:from_account_id]==account_id
                bal -= e.payload[:amount]
              elsif e.payload[:to_account_id]==account_id
                bal += e.payload[:amount]
              end
            end
          end
        end
        AccountState.new(bal, currency)
      end

      def fold_state(events, from_id, to_id)
        from_acc = fold_account(events, from_id)
        to_acc = fold_account(events, to_id)
        ids = events.select { |e| e.event_type=='MoneyTransferred' }.map { |e| e.payload[:transfer_id] }
        TransferState.new(from_acc, to_acc, ids)
      end

      def decide(cmd, state)
        if (err=validate(cmd))
          return Failure.new(success:false, error: err)
        end
        unless state.from_account && state.to_account
          return Failure.new(success:false, error: Error.new('AccountNotFound','One or both accounts not found'))
        end
        if state.from_account.currency != state.to_account.currency
          return Failure.new(success:false, error: Error.new('InvalidCurrency','Currencies mismatch'))
        end
        cur = state.from_account.currency
        if cmd[:currency] && cmd[:currency] != cur
          return Failure.new(success:false, error: Error.new('InvalidCurrency','Currency mismatch with account'))
        end
        if state.existing_ids.include?(cmd[:transfer_id])
          return Failure.new(success:false, error: Error.new('DuplicateTransfer','Transfer ID exists'))
        end
        if state.from_account.balance < cmd[:amount]
          return Failure.new(success:false, error: Error.new('InsufficientFunds','Not enough balance'))
        end
        event = Banking::TransferMoney::MoneyTransferredEvent.new(
          from_account_id: cmd[:from_account_id],
          to_account_id: cmd[:to_account_id],
          amount: cmd[:amount],
          currency: cur,
          transfer_id: cmd[:transfer_id]
        )
        Success.new(success:true, event: event)
      end
    end
  end
end 