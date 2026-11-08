# frozen_string_literal: true

RSpec.describe CheckoutTax do
  it "has a semantic version number" do
    expect(CheckoutTax::VERSION).to match(/\A\d+\.\d+\.\d+\z/)
  end
end
