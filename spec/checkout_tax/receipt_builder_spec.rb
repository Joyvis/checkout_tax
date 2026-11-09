# frozen_string_literal: true

RSpec.describe CheckoutTax::ReceiptBuilder do
  subject(:builder) { described_class.new(tax_policy: CheckoutTax::TaxPolicy.new(rules: rules)) }

  let(:rules) { [CheckoutTax::TaxRules::BasicSalesTax.new, CheckoutTax::TaxRules::ImportDuty.new] }

  def basket(*rows)
    items = rows.map do |quantity, description, price, tax_class, imported|
      build(:line_item, quantity: quantity, description: description,
                        unit_price: CheckoutTax::Money.parse(price), tax_class: tax_class, imported: imported)
    end
    CheckoutTax::Basket.new(items: items)
  end

  def summary(receipt)
    {
      lines: receipt.lines.map { |line| [line.item.description, line.line_total.to_s] },
      sales_taxes: receipt.sales_taxes.to_s,
      total: receipt.total.to_s
    }
  end

  it "computes reference basket 1" do
    receipt = builder.build(basket([2, "book", "12.49", :books, false],
                                   [1, "music CD", "14.99", :general, false],
                                   [1, "chocolate bar", "0.85", :food, false]))

    expect(summary(receipt)).to eq(
      lines: [["book", "24.98"], ["music CD", "16.49"], ["chocolate bar", "0.85"]],
      sales_taxes: "1.50",
      total: "42.32"
    )
  end

  it "computes reference basket 2" do
    receipt = builder.build(basket([1, "imported box of chocolates", "10.00", :food, true],
                                   [1, "imported bottle of perfume", "47.50", :general, true]))

    expect(summary(receipt)).to eq(
      lines: [["imported box of chocolates", "10.50"], ["imported bottle of perfume", "54.65"]],
      sales_taxes: "7.65",
      total: "65.15"
    )
  end

  it "computes reference basket 3" do
    receipt = builder.build(basket([1, "imported bottle of perfume", "27.99", :general, true],
                                   [1, "bottle of perfume", "18.99", :general, false],
                                   [1, "packet of headache pills", "9.75", :medical, false],
                                   [3, "imported boxes of chocolates", "11.25", :food, true]))

    expect(summary(receipt)).to eq(
      lines: [["imported bottle of perfume", "32.19"], ["bottle of perfume", "20.89"],
              ["packet of headache pills", "9.75"], ["imported boxes of chocolates", "35.55"]],
      sales_taxes: "7.90",
      total: "98.38"
    )
  end

  it "exposes unit tax and line tax for each line" do
    line = builder.build(basket([3, "imported boxes of chocolates", "11.25", :food, true])).lines.first

    expect([line.unit_tax.to_s, line.line_tax.to_s]).to eq(["0.60", "1.80"])
  end

  it "returns an immutable receipt" do
    receipt = builder.build(basket([1, "book", "12.49", :books, false]))

    expect([receipt.frozen?, receipt.lines.frozen?]).to eq([true, true])
  end
end
