# frozen_string_literal: true

RSpec.describe CheckoutTax::TextFormatter do
  include_context "with a sample receipt"

  it "renders one line per item, then sales taxes and total, ending with a newline" do
    expect(described_class.render(receipt)).to eq(<<~TEXT)
      2 book: 24.98
      3 imported boxes of chocolates: 35.55
      Sales Taxes: 1.80
      Total: 60.53
    TEXT
  end
end
