#!/usr/bin/env ruby
# frozen_string_literal: true

$LOAD_PATH.unshift(File.expand_path('../../lib', __dir__))
require 'eventstore_ruby'
require_relative 'features/open_bank_account/shell'
require_relative 'features/list_accounts/projector'
require_relative 'features/list_accounts/handler'
require_relative 'features/list_accounts/listener'
require_relative 'features/deposit_money/shell'
require_relative 'features/withdraw_money/shell'
require_relative 'features/transfer_money/shell'
require_relative 'features/analytics/projector'
require_relative 'features/analytics/listener'
require_relative 'features/analytics/query'
require_relative 'features/get_account/shell'
require 'pg'

module Banking
  class CLI
    def initialize
      conn = ENV['DATABASE_URL']
      if conn.nil? || conn.strip.empty?
        abort '❌ DATABASE_URL environment variable is required (e.g. postgres://user:pass@host:5432/db)'
      end

      @store = EventStoreRuby::PostgresEventStore.new(connection_string: conn)
      @store.initialize_database
      Banking::ListAccounts::Projector.create_table(conn)
      @stop_listener = Banking::ListAccounts::Listener.start(@store, conn)

      # analytics setup
      Banking::Analytics::Projector.create_table(conn)
      @stop_analytics_listener = Banking::Analytics::Listener.start(@store, conn)
      @conn_str = conn
    end

    def start
      loop do
        puts "\nBanking Demo\n1. Open Account\n2. List Accounts\n3. Deposit Money\n4. Withdraw Money\n5. Transfer Money\n6. View Account Balance\n7. View Account Analytics\n98. Rebuild Analytics Projections\n99. Rebuild Account Projections\n0. Exit"
        print 'Choice: '
        choice = STDIN.gets&.chomp
        case choice
        when '1'
          open_account
        when '2'
          list_accounts
        when '3'
          deposit_money
        when '4'
          withdraw_money
        when '5'
          transfer_money
        when '6'
          view_balance
        when '7'
          view_analytics
        when '98'
          rebuild_analytics
        when '99'
          rebuild_account_projections
        when '0', nil
          puts 'Bye!'
          finalize
          break
        else
          puts 'Unknown option'
        end
      end
    end

    private

    def open_account
      print 'Customer name: '
      name = STDIN.gets&.chomp
      print 'Account type (checking/savings) [checking]: '
      acc_type = STDIN.gets&.chomp
      acc_type = nil if acc_type == ''
      print 'Initial deposit [0]: '
      dep = STDIN.gets&.chomp
      initial = dep.to_f if dep && !dep.empty?
      cmd = {
        customer_name: name,
        account_type: acc_type,
        initial_deposit: initial,
        currency: 'USD'
      }
      result = Banking::OpenBankAccount::Shell.execute(@store, cmd)
      if result.success?
        puts "✅ Account opened with id #{result.event.account_id}"
      else
        puts "❌ #{result.error.message}"
      end
    end

    def list_accounts
      if @conn_str
        result = Banking::ListAccounts::Handler.call(@conn_str)
        if result.total_count.zero?
          puts 'No accounts found.'
        else
          puts "\nAccounts (#{result.total_count}):"
          result.accounts.each_with_index do |acc, idx|
            puts "#{idx+1}. #{acc.customer_name} (#{acc.account_type}) - Balance: #{acc.balance} #{acc.currency} | id: #{acc.account_id}"
          end
        end
      else
        puts 'Listing accounts requires DATABASE_URL/Postgres setup.'
      end
    end

    def deposit_money
      print 'Account ID: '
      acc_id = STDIN.gets&.chomp
      print 'Amount: '
      amt = STDIN.gets&.chomp.to_f
      print 'Currency [leave blank to use account currency]: '
      cur = STDIN.gets&.chomp
      cmd = {
        account_id: acc_id,
        amount: amt,
        currency: cur.empty? ? nil : cur,
        deposit_id: "deposit-#{Time.now.to_i}"
      }
      result = Banking::DepositMoney::Shell.execute(@store, cmd)
      if result.success?
        puts "✅ Deposited #{result.event.amount} #{result.event.currency}"
      else
        puts "❌ #{result.error.message}"
      end
    end

    def withdraw_money
      print 'Account ID: '
      acc_id = STDIN.gets&.chomp
      print 'Amount to withdraw: '
      amt = STDIN.gets&.chomp.to_f
      print 'Currency [leave blank to use account currency]: '
      cur = STDIN.gets&.chomp
      cmd = {
        account_id: acc_id,
        amount: amt,
        currency: cur.empty? ? nil : cur,
        withdrawal_id: "withdrawal-#{Time.now.to_i}"
      }
      result = Banking::WithdrawMoney::Shell.execute(@store, cmd)
      if result.success?
        puts "✅ Withdrawn #{result.event.amount} #{result.event.currency}"
      else
        puts "❌ #{result.error.message}"
      end
    end

    def transfer_money
      print 'From Account ID: '
      from_id = STDIN.gets&.chomp
      print 'To Account ID: '
      to_id = STDIN.gets&.chomp
      print 'Amount: '
      amt = STDIN.gets&.chomp.to_f
      print 'Currency [leave blank to use accounts currency]: '
      cur = STDIN.gets&.chomp
      cmd = {
        from_account_id: from_id,
        to_account_id: to_id,
        amount: amt,
        currency: cur.empty? ? nil : cur,
        transfer_id: "transfer-#{Time.now.to_i}"
      }
      result = Banking::TransferMoney::Shell.execute(@store, cmd)
      if result.success?
        puts "✅ Transferred #{result.event.amount} #{result.event.currency}"
      else
        puts "❌ #{result.error.message}"
      end
    end

    def view_balance
      print 'Account ID: '
      acc_id = STDIN.gets&.chomp
      account = Banking::GetAccount::Shell.execute(@store, acc_id)
      if account
        puts "✅ Account Information:"
        puts "Account ID: #{account[:account_id]}"
        puts "Customer: #{account[:customer_name]}"
        puts "Type: #{account[:account_type]}"
        puts "Balance: #{account[:balance]} #{account[:currency]}"
        puts "Opened: #{account[:opened_at].iso8601}" if account[:opened_at].respond_to?(:iso8601)
      else
        puts 'Account not found'
      end
    end

    def finalize
      @stop_listener&.call
      @stop_analytics_listener&.call
      @store.close if @store.respond_to?(:close)
    end

    def view_analytics
      print 'How many recent months to show? [12]: '
      m_in = STDIN.gets&.chomp
      months = m_in.to_i > 0 ? m_in.to_i : 12
      res = Banking::Analytics::Query.call(@conn_str, months: months)
      if res.monthly_stats.empty?
        puts 'No analytics data.'
        return
      end
      puts "\n📈 Account Opening Statistics (Last #{months} months):\n"
      total = 0
      res.monthly_stats.each_with_index do |stat, idx|
        puts "#{idx+1}. #{stat.month_name} #{stat.year}"
        puts "   New Accounts: #{stat.account_openings}"
        puts "   Total Accounts: #{stat.total_accounts}"
        puts
        total += stat.account_openings
      end
      puts "📊 Summary:"
      puts "   Total New Accounts: #{total}"
      puts "   Average per Month: #{(total.to_f / res.monthly_stats.size).round(1)}"
    end

    def rebuild_analytics
      puts "\n🔄 Rebuild Analytics Projections"
      puts "⚠️  This will clear all existing analytics data and replay account opening events."
      print 'Are you sure you want to proceed? (y/N): '
      ans = STDIN.gets&.chomp.to_s.downcase
      return puts('❌ Analytics rebuild cancelled') unless %w[y yes].include?(ans)

      Banking::Analytics::Projector.rebuild(@store, @conn_str)
    end

    def rebuild_account_projections
      puts "\n🔄 Rebuild Account Projections"
      puts "⚠️  This will clear all existing account data and replay all events."
      print 'Are you sure you want to proceed? (y/N): '
      ans = STDIN.gets&.chomp.to_s.downcase
      return puts('❌ Rebuild cancelled') unless %w[y yes].include?(ans)

      Banking::ListAccounts::Projector.rebuild(@store, @conn_str)
    end
  end
end

if $PROGRAM_NAME == __FILE__
  Banking::CLI.new.start
end 