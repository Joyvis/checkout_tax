# frozen_string_literal: true

RSpec.describe CheckoutTax::MalformedPayloadError do
  subject(:error) { described_class.new(code: "malformed_json", message: "unexpected token") }

  it "is a library error with an empty detail list" do
    expect([error, error.details]).to match([be_a(CheckoutTax::Error), []])
  end

  it "renders the error envelope with its own code" do
    expect(error.to_h).to eq(error: { code: "malformed_json", message: "unexpected token", details: [] })
  end
end
