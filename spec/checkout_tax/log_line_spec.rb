# frozen_string_literal: true

RSpec.describe CheckoutTax::LogLine do
  let(:fields) do
    {
      source: "checkout_tax",
      event: "invalid_payload",
      correlation_id: "abc-123",
      errors: [{ path: "items[0].unit_price", code: "invalid_format" }, { path: "items[1].tax_class", code: "missing" }]
    }
  end

  it "renders JSON" do
    expect(JSON.parse(described_class.render(fields, format: :json))).to eq(JSON.parse(JSON.generate(fields)))
  end

  it "renders logfmt, flattening error lists" do
    expect(described_class.render(fields, format: :logfmt)).to eq(
      "source=checkout_tax event=invalid_payload correlation_id=abc-123 " \
      "errors=items[0].unit_price:invalid_format,items[1].tax_class:missing"
    )
  end

  it "quotes logfmt values containing spaces, quotes or equals signs" do
    expect(described_class.render({ message: "undefined method 'x' for nil" }, format: :logfmt))
      .to eq('message="undefined method \'x\' for nil"')
  end

  it "lists the supported formats" do
    expect(described_class::FORMATS).to eq(%i[json logfmt])
  end
end
