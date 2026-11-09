# frozen_string_literal: true

RSpec.describe CheckoutTax::TaxClass do
  it "defines the vocabulary of the contract" do
    expect(described_class::ALL).to eq(%i[books food medical general])
  end

  it "recognises members of the vocabulary" do
    expect(described_class.valid?(:food)).to be(true)
  end

  it "rejects anything else, including strings" do
    expect([:groceries, "food", nil].map { |value| described_class.valid?(value) }).to all(be(false))
  end
end
