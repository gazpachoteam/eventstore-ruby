module Banking
  module ListAccounts
    Account = Struct.new(:account_id, :customer_name, :account_type, :balance, :currency, :opened_at, :last_updated_at, keyword_init: true)
    QueryResult = Struct.new(:accounts, :total_count, keyword_init: true)
  end
end 