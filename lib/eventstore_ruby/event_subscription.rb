module EventStoreRuby
  # Represents an active subscription to an EventStore.
  class EventSubscription
    attr_reader :id

    def initialize(id, unsubscribe_proc)
      @id = id
      @unsubscribe_proc = unsubscribe_proc
      freeze
    end

    def unsubscribe
      @unsubscribe_proc.call
    end
  end
end 