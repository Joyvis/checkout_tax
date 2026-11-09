# frozen_string_literal: true

RSpec.describe CheckoutTax::ReceiptSerializer do
  include_context "with a sample receipt"

  it "serialises the receipt with money as strings and references echoed back" do
    expect(described_class.call(receipt)).to eq(
      items: [
        { description: "book", quantity: 2, unit_price: "12.49", unit_tax: "0.00", line_total: "24.98" },
        { reference: "line-7", description: "imported boxes of chocolates", quantity: 3,
          unit_price: "11.25", unit_tax: "0.60", line_total: "35.55" }
      ],
      sales_taxes: "1.80",
      total: "60.53"
    )
  end
end
