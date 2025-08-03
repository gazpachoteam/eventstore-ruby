module Banking
  module Analytics
    MonthlyStat = Struct.new(:year, :month_name, :account_openings, :total_accounts, keyword_init: true)
    Result = Struct.new(:monthly_stats, keyword_init: true)
  end
end 