require_relative 'projector'

module Banking
  module Analytics
    module Query
      module_function
      def call(conn_str, months: 12)
        Projector.query(conn_str, months: months)
      end
    end
  end
end 