module Banking
  module OpenBankAccount
    module Core
      SUPPORTED_CURRENCIES = %w[USD EUR GBP].freeze
      SUPPORTED_ACCOUNT_TYPES = %w[checking savings].freeze
      MAX_INITIAL_DEPOSIT = 1_000_000

      OpenAccountError = Struct.new(:type, :message)
      OpenAccountState = Struct.new(:existing_customer_names)
      OpenAccountSuccess = Struct.new(:success, :event, keyword_init: true) do
        def success? = success
      end
      OpenAccountFailure = Struct.new(:success, :error, keyword_init: true) do
        def success? = success
      end

      module_function

      def validate_command(cmd)
        return OpenAccountError.new('InvalidCustomerName', 'Customer name is required') if cmd[:customer_name].to_s.strip.empty?
        return OpenAccountError.new('InvalidCustomerName', 'Customer name must be at least 2 characters') if cmd[:customer_name].strip.length < 2

        if cmd[:account_type] && !SUPPORTED_ACCOUNT_TYPES.include?(cmd[:account_type])
          return OpenAccountError.new('InvalidAccountType', "Account type must be one of: #{SUPPORTED_ACCOUNT_TYPES.join(', ')}")
        end

        initial_deposit = cmd[:initial_deposit] || 0
        return OpenAccountError.new('InvalidInitialDeposit', 'Initial deposit cannot be negative') if initial_deposit.negative?
        if initial_deposit > MAX_INITIAL_DEPOSIT
          return OpenAccountError.new('InvalidInitialDeposit', "Initial deposit cannot exceed #{MAX_INITIAL_DEPOSIT}")
        end

        if cmd[:currency] && !SUPPORTED_CURRENCIES.include?(cmd[:currency])
          return OpenAccountError.new('InvalidCurrency', "Currency #{cmd[:currency]} is not supported")
        end

        nil
      end

      def fold_state(events)
        names = events.select { |e| e.event_type == 'BankAccountOpened' }.map { |e| e.payload[:customer_name] }
        OpenAccountState.new(names)
      end

      def decide(cmd, account_id, state)
        account_type = cmd[:account_type] || 'checking'
        unless SUPPORTED_ACCOUNT_TYPES.include?(account_type)
          return OpenAccountFailure.new(success: false, error: OpenAccountError.new('InvalidAccountType', "Account type must be one of: #{SUPPORTED_ACCOUNT_TYPES.join(', ')}"))
        end

        cmd_with_defaults = cmd.dup
        cmd_with_defaults[:account_type] = account_type
        cmd_with_defaults[:currency] ||= 'USD'

        if (err = validate_command(cmd_with_defaults))
          return OpenAccountFailure.new(success: false, error: err)
        end

        if state.existing_customer_names.include?(cmd_with_defaults[:customer_name].strip)
          return OpenAccountFailure.new(success: false, error: OpenAccountError.new('InvalidCustomerName', 'Customer name already exists'))
        end

        event = BankAccountOpenedEvent.new(
          account_id: account_id,
          customer_name: cmd_with_defaults[:customer_name].strip,
          account_type: cmd_with_defaults[:account_type],
          initial_deposit: cmd_with_defaults[:initial_deposit] || 0,
          currency: cmd_with_defaults[:currency]
        )
        OpenAccountSuccess.new(success: true, event: event)
      end
    end # module Core
  end
end 