# frozen_string_literal: true

RSpec.describe CheckoutTax::TaxPolicy do
  subject(:policy) { described_class.new(rules: default_rules) }

  let(:default_rules) { [CheckoutTax::TaxRules::BasicSalesTax.new, CheckoutTax::TaxRules::ImportDuty.new] }

  def item(price, tax_class: :general, imported: false)
    build(:line_item, unit_price: CheckoutTax::Money.parse(price), tax_class: tax_class, imported: imported)
  end

  {
    "domestic general item" => [["14.99", { tax_class: :general }], "1.50"],
    "exempt item" => [["9.75", { tax_class: :medical }], "0.00"],
    "imported exempt item" => [["11.25", { tax_class: :food, imported: true }], "0.60"],
    "imported general item" => [["47.50", { tax_class: :general, imported: true }], "7.15"],
    "imported general item with both taxes rounded up" => [["27.99", { tax_class: :general, imported: true }], "4.20"]
  }.each do |label, ((price, options), expected)|
    it "taxes a #{label} at #{expected} per unit" do
      expect(policy.unit_tax(item(price, **options)).to_s).to eq(expected)
    end
  end

  it "rounds each rule separately before summing" do
    # Combined 15% of 1.10 = 0.165 -> 0.20; separately 0.11 -> 0.15 plus 0.055 -> 0.10.
    expect(policy.unit_tax(item("1.10", imported: true)).to_s).to eq("0.25")
  end

  it "is zero when no rule applies" do
    expect(described_class.new(rules: []).unit_tax(item("10.00"))).to eq(CheckoutTax::Money.zero)
  end

  it "accepts any object honouring the rule contract" do
    flat_rule = Struct.new(:rate) { def applies_to?(_item) = true }.new(3)

    expect(described_class.new(rules: [flat_rule]).unit_tax(item("10.00")).to_s).to eq("0.30")
  end

  it "is immutable" do
    expect(policy.rules).to be_frozen
  end
end
