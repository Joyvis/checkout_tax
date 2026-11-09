# frozen_string_literal: true

# A receipt with an exempt domestic line and an imported line carrying a reference.
RSpec.shared_context "with a sample receipt" do
  let(:receipt) do
    payload = build(:payload, items: [
                      build(:item_payload, description: "book", quantity: 2, unit_price: "12.49", tax_class: "books"),
                      build(:item_payload, description: "imported boxes of chocolates", quantity: 3,
                                           unit_price: "11.25", tax_class: "food", imported: true)
                      .merge("reference" => "line-7")
                    ])
    CheckoutTax::Calculator.new.call(payload)
  end
end
