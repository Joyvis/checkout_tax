# frozen_string_literal: true

RSpec.describe CheckoutTax::TaxRules::ImportDuty do
  subject(:rule) { described_class.new }

  it "charges 5% by default" do
    expect(rule.rate).to eq(5)
  end

  it "applies to imported items of every tax class" do
    items = CheckoutTax::TaxClass::ALL.map { |tax_class| build(:line_item, :imported, tax_class: tax_class) }

    expect(items.map { |item| rule.applies_to?(item) }).to all(be(true))
  end

  it "does not apply to domestic items" do
    expect(rule.applies_to?(build(:line_item, imported: false))).to be(false)
  end

  it "accepts a different rate" do
    expect(described_class.new(rate: 8).rate).to eq(8)
  end

  it "is immutable" do
    expect(rule).to be_frozen
  end

  ["5", -5].each do |rate|
    it "rejects rate = #{rate.inspect}" do
      expect { described_class.new(rate: rate) }.to raise_error(ArgumentError, /rate/)
    end
  end
end
