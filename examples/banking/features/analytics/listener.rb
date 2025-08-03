require_relative 'projector'

module Banking
  module Analytics
    module Listener
      module_function

      def start(event_store, conn_str)
        sub = event_store.subscribe do |events|
          events.each { |e| Projector.process_event(conn_str, e) }
        end
        -> { sub.unsubscribe }
      end
    end
  end
end 