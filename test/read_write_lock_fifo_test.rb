require_relative 'test_helper'

class ReadWriteLockFIFOTest < Minitest::Test
  def setup
    @lock = EventStoreRuby::ReadWriteLockFIFO.new
  end

  def test_fifo_order
    results = []

    # acquire initial writer to block
    @lock.acquire_write
    results << 'initial writer acquired'

    reader1 = Thread.new do
      @lock.acquire_read
      results << 'reader1 acquired'
      sleep 0.03
      @lock.release_read
      results << 'reader1 released'
    end

    writer1 = Thread.new do
      @lock.acquire_write
      results << 'writer1 acquired'
      sleep 0.04
      @lock.release_write
      results << 'writer1 released'
    end

    reader2 = Thread.new do
      @lock.acquire_read
      results << 'reader2 acquired'
      sleep 0.02
      @lock.release_read
      results << 'reader2 released'
    end

    reader3 = Thread.new do
      @lock.acquire_read
      results << 'reader3 acquired'
      sleep 0.025
      @lock.release_read
      results << 'reader3 released'
    end

    writer2 = Thread.new do
      @lock.acquire_write
      results << 'writer2 acquired'
      sleep 0.03
      @lock.release_write
      results << 'writer2 released'
    end

    # release initial writer after small delay so others queue up
    sleep 0.01
    @lock.release_write
    results << 'initial writer released'

    [reader1, writer1, reader2, reader3, writer2].each(&:join)

    # evaluate order
    r1_idx = results.index('reader1 acquired')
    w1_idx = results.index('writer1 acquired')
    r2_idx = results.index('reader2 acquired')
    r3_idx = results.index('reader3 acquired')
    w2_idx = results.index('writer2 acquired')

    assert r1_idx < w1_idx, 'R1 should acquire before W1'
    assert w1_idx < r2_idx, 'W1 before R2'
    assert w1_idx < r3_idx, 'W1 before R3'
    assert r2_idx < w2_idx, 'R2 before W2'
    assert r3_idx < w2_idx, 'R3 before W2'

    r1_rel_idx = results.index('reader1 released')
    assert r2_idx > r1_rel_idx, 'R2 starts after R1 released'
    assert r3_idx > r1_rel_idx, 'R3 starts after R1 released'
  end
end 