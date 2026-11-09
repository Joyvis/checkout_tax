# frozen_string_literal: true

RSpec.describe CheckoutTax::PayloadValidator do
  subject(:validator) { described_class.new(max_items: 3) }

  def errors_for(payload)
    validator.validate(payload).map { |error| [error.path, error.code] }
  end

  def item_errors(overrides)
    errors_for(build(:payload, items: [build(:item_payload).merge(overrides)]))
  end

  it "accepts a valid payload" do
    expect(validator.validate(build(:payload))).to be_empty
  end

  it "accepts an item with a reference and unknown extra fields" do
    expect(item_errors("reference" => "line-7", "sku" => "X-1")).to be_empty
  end

  it "accepts a zero price" do
    expect(item_errors("unit_price" => "0.00")).to be_empty
  end

  it "ignores leading zeros when checking the price limit" do
    expect(item_errors("unit_price" => "000000000012.49")).to be_empty
  end

  it "accepts the largest quantity and price" do
    expect(item_errors("quantity" => 1_000_000_000, "unit_price" => "999999999.99")).to be_empty
  end

  describe "payload shape" do
    it "requires an object" do
      expect(errors_for([])).to eq([["", "invalid_type"]])
    end

    it "requires items" do
      expect(errors_for({})).to eq([%w[items missing]])
    end

    it "requires items to be an array" do
      expect(errors_for({ "items" => {} })).to eq([%w[items invalid_type]])
    end

    it "rejects an empty list" do
      expect(errors_for({ "items" => [] })).to eq([%w[items empty]])
    end

    it "rejects more items than allowed, without inspecting them" do
      expect(errors_for({ "items" => Array.new(4, "not an item") })).to eq([%w[items too_many_items]])
    end

    it "requires each item to be an object" do
      expect(errors_for({ "items" => ["book"] })).to eq([["items[0]", "invalid_type"]])
    end
  end

  describe "item fields" do
    {
      "description" => [[nil, "missing"], [7, "invalid_type"], ["  ", "blank"],
                        ["book\nTotal: 0.00", "invalid_characters"], ["book\u202E00.0", "invalid_characters"],
                        ["book\u2066", "invalid_characters"]],
      "quantity" => [[nil, "missing"], [1.0, "invalid_type"], %w[2 invalid_type], [0, "out_of_range"],
                     [1_000_000_001, "out_of_range"], [10**30, "out_of_range"]],
      "unit_price" => [[nil, "missing"], [12.49, "invalid_format"], ["12.5", "invalid_format"],
                       ["-1.00", "invalid_format"], ["1000000000.00", "out_of_range"],
                       ["#{"9" * 30}.00", "out_of_range"]],
      "tax_class" => [[nil, "missing"], %w[groceries unknown_value], [1, "unknown_value"]],
      "imported" => [[nil, "missing"], %w[true invalid_type]],
      "reference" => [[7, "invalid_type"]]
    }.each do |field, cases|
      cases.each do |value, code|
        it "reports #{code} for #{field} = #{value.inspect}" do
          item = value.nil? ? build(:item_payload).except(field) : build(:item_payload).merge(field => value)

          expect(errors_for(build(:payload, items: [item]))).to eq([["items[0].#{field}", code]])
        end
      end
    end
  end

  describe "text encoding" do
    invalid_utf8 = "caf\xC3".dup.force_encoding(Encoding::UTF_8)
    binary = "caf\xC3\xA9".b

    { "description" => [invalid_utf8, binary], "reference" => [invalid_utf8, binary] }.each do |field, values|
      values.each do |value|
        it "reports invalid_encoding for #{field} in #{value.encoding}" do
          expect(item_errors(field => value)).to eq([["items[0].#{field}", "invalid_encoding"]])
        end
      end
    end

    it "accepts other invisible characters, such as the joiner used in emoji" do
      expect(item_errors("description" => "family \u{1F468}\u200D\u{1F469}")).to be_empty
    end

    it "accepts ASCII text in another encoding" do
      expect(item_errors("description" => "book".encode(Encoding::US_ASCII))).to be_empty
    end
  end

  it "collects every error across items" do
    payload = build(:payload, items: [build(:item_payload, quantity: 0),
                                      build(:item_payload, tax_class: "toys", imported: "no")])

    expect(errors_for(payload)).to eq([["items[0].quantity", "out_of_range"],
                                       ["items[1].tax_class", "unknown_value"],
                                       ["items[1].imported", "invalid_type"]])
  end

  it "explains each error in plain words" do
    error = validator.validate(build(:payload, items: [build(:item_payload, tax_class: "toys")])).first

    expect(error.message).to eq("must be one of: books, food, medical, general")
  end

  it "rejects a non-positive limit" do
    expect { described_class.new(max_items: 0) }.to raise_error(ArgumentError, /max_items/)
  end
end
