require 'concurrent'

module EventStoreRuby
  # In-memory notifier broadcasting EventRecord arrays to subscribers.
  class MemoryEventStreamNotifier
    def initialize
      @subscriptions = {}
      @counter = 0
      @mutex = Mutex.new
    end

    # Subscribe with a handler Proc accepting events Array<EventRecord>.
    # Returns EventSubscription.
    def subscribe(handle)
      raise ArgumentError, 'handle must respond_to :call' unless handle.respond_to?(:call)

      id = nil
      unsubscribe_proc = nil

      @mutex.synchronize do
        id = "notifier-sub-#{@counter += 1}"
        @subscriptions[id] = handle
        unsubscribe_proc = -> {
          @mutex.synchronize { @subscriptions.delete(id) }
        }
      end

      EventSubscription.new(id, unsubscribe_proc)
    end

    # Notify subscribers concurrently; errors are rescued and printed.
    def notify(events)
      return if events.empty?
      subs = nil
      @mutex.synchronize { subs = @subscriptions.values.dup }

      # run each handler in a future so notification order is preserved per subscription but not blocked by others
      futures = subs.map do |handle|
        Concurrent::Future.execute do
          begin
            handle.call(events)
          rescue StandardError => e
            Kernel.warn "notifiers-memory-err01: Error notifying subscriber: #{e.message}\n#{e.backtrace.join("\n")}"
          end
        end
      end

      futures.each(&:wait) # Equivalent to Promise.allSettled
    end

    def close
      @mutex.synchronize { @subscriptions.clear }
    end
  end
end 