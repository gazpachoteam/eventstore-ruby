# frozen_string_literal: true

module EventStoreRuby
  # A deterministic FIFO read-write lock mirroring the original TypeScript logic
  # but using explicit ticket numbers so Ruby thread scheduling cannot reorder
  # requests. Readers queued before a writer are granted together; writers get
  # exclusive access in the exact order they arrived.
  class ReadWriteLockFIFO
    Entry = Struct.new(:type, :ticket, :cond, :granted)

    def initialize
      @read_count = 0
      @write_locked = false
      @queue = []
      @next_ticket = 0
      @mutex = Mutex.new
    end

    # Acquire a read lock (blocks until granted)
    def acquire_read
      wait_for_grant(create_entry(:read))
    end

    # Acquire a write lock (blocks until granted)
    def acquire_write
      wait_for_grant(create_entry(:write))
    end

    def release_read
      @mutex.synchronize do
        raise 'No read locks to release' if @read_count.zero?
        @read_count -= 1
        process_queue if @read_count.zero?
      end
    end

    def release_write
      @mutex.synchronize do
        raise 'No write lock to release' unless @write_locked
        @write_locked = false
        process_queue
      end
    end

    private

    def create_entry(type)
      @mutex.synchronize do
        ticket = (@next_ticket += 1)
        entry = Entry.new(type, ticket, ConditionVariable.new, false)
        @queue << entry
        process_queue
        entry
      end
    end

    def wait_for_grant(entry)
      @mutex.synchronize do
        entry.cond.wait(@mutex) until entry.granted
      end
      nil
    end

    # Grant locks according to arrival order
    def process_queue
      # called with mutex held
      loop do
        break if @queue.empty?

        head = @queue.first

        if head.type == :write
          # writers need exclusive access
          break if @read_count.positive? || @write_locked

          grant_write(head)
          @queue.shift
          break # single writer granted
        else
          # grant all contiguous readers at front
          break if @write_locked

          readers = take_contiguous_front_readers
          break if readers.empty?

          readers.each { |e| grant_read(e) }
          break
        end
      end
    end

    def take_contiguous_front_readers
      readers = []
      while (entry = @queue.first) && entry.type == :read
        readers << @queue.shift
      end
      readers
    end

    def grant_read(entry)
      entry.granted = true
      @read_count += 1
      entry.cond.signal
    end

    def grant_write(entry)
      entry.granted = true
      @write_locked = true
      entry.cond.signal
    end
  end
end 