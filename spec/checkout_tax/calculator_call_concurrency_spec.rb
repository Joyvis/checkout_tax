# frozen_string_literal: true

# One Calculator shared by many threads, as a host app would build it at boot (ADR 0009).
RSpec.describe CheckoutTax::Calculator, "#call" do
  let(:calculator) { described_class.new }
  let(:thread_count) { 16 }
  let(:calls_per_thread) { 200 }

  # Each thread's cart has its own quantity, so a mixed-up receipt shows up in the total.
  def payload_for(index)
    build(:payload, items: [build(:item_payload, quantity: index + 1, unit_price: "10.00", imported: true),
                            build(:item_payload, tax_class: "books", unit_price: "1.00")])
  end

  # (10.00 + 1.00 basic + 0.50 import) * quantity + 1.00 exempt book
  def expected_total(index) = format("%.2f", (11.5 * (index + 1)) + 1)

  it "gives every thread sharing one instance exactly its own receipt" do
    totals = Array.new(thread_count) do |index|
      payload = payload_for(index)
      Thread.new { Array.new(calls_per_thread) { calculator.call(payload).total.to_s }.uniq }
    end.map(&:value)

    expect(totals).to eq(Array.new(thread_count) { |index| [expected_total(index)] })
  end
end
