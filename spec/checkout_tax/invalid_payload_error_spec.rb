# frozen_string_literal: true

RSpec.describe CheckoutTax::InvalidPayloadError do
  subject(:error) do
    described_class.new([
                          CheckoutTax::ErrorDetail.new(path: "items[0].quantity", code: "out_of_range",
                                                       message: "must be greater than 0"),
                          CheckoutTax::ErrorDetail.new(path: "items[1].tax_class", code: "missing",
                                                       message: "is required")
                        ])
  end

  it "is a library error" do
    expect(error).to be_a(CheckoutTax::Error)
  end

  it "summarises the details in its message" do
    expect(error.message).to eq("payload has 2 errors: items[0].quantity must be greater than 0; " \
                                "items[1].tax_class is required")
  end

  it "renders the error envelope" do
    expect(error.to_h).to eq(
      error: {
        code: "invalid_payload",
        message: error.message,
        details: [
          { path: "items[0].quantity", code: "out_of_range", message: "must be greater than 0" },
          { path: "items[1].tax_class", code: "missing", message: "is required" }
        ]
      }
    )
  end
end
