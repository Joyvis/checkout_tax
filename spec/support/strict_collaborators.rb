# frozen_string_literal: true

# Doubles that implement only the documented collaborator contracts (ADR 0008). Calling any
# other method on them fails the example.
module StrictCollaborators
  def strict_logger
    instance_double(LoggerContract, warn: nil, error: nil)
  end

  # Runs the block like a real instrumenter and records each event.
  def recording_instrumenter(events = [])
    instrumenter = instance_double(InstrumenterContract)
    allow(instrumenter).to receive(:instrument) do |name, payload, &block|
      events << [name, payload]
      block.call
    end
    instrumenter
  end

  # The contracts, as classes the doubles can verify against.
  class LoggerContract
    def warn(_message) = nil
    def error(_message) = nil
  end

  class InstrumenterContract
    def instrument(_name, _payload) = yield
  end
end

RSpec.configure do |config|
  config.include StrictCollaborators
end
