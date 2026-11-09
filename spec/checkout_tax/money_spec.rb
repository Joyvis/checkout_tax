# frozen_string_literal: true

RSpec.describe CheckoutTax::Money do
  describe ".parse" do
    it "reads a decimal string with two places into cents" do
      expect(described_class.parse("12.49")).to eq(described_class.new(cents: 1249))
    end

    it "accepts zero" do
      expect(described_class.parse("0.00")).to eq(described_class.zero)
    end

    ["12.4", "12.499", "-1.00", "1,00", "", " 1.00", "abc"].each do |input|
      it "rejects #{input.inspect}" do
        expect { described_class.parse(input) }.to raise_error(ArgumentError, /decimal string/)
      end
    end

    it "rejects non-string input" do
      expect { described_class.parse(12.49) }.to raise_error(ArgumentError)
    end
  end

  describe ".new" do
    it "rejects negative cents" do
      expect { described_class.new(cents: -1) }.to raise_error(ArgumentError, /non-negative Integer/)
    end

    it "rejects non-integer cents" do
      expect { described_class.new(cents: 12.5) }.to raise_error(ArgumentError, /non-negative Integer/)
    end

    it "is immutable" do
      expect(described_class.new(cents: 1)).to be_frozen
    end
  end

  describe "#+" do
    it "adds amounts" do
      expect(described_class.parse("1.50") + described_class.parse("0.85"))
        .to eq(described_class.parse("2.35"))
    end
  end

  describe "#*" do
    it "multiplies by a quantity" do
      expect(described_class.parse("12.49") * 2).to eq(described_class.parse("24.98"))
    end

    it "rejects non-integer factors" do
      expect { described_class.parse("1.00") * 1.5 }.to raise_error(ArgumentError)
    end
  end

  describe "#percent_rounded_up" do
    {
      ["14.99", 10] => "1.50",
      ["47.50", 10] => "4.75",
      ["47.50", 5] => "2.40",
      ["27.99", 10] => "2.80",
      ["27.99", 5] => "1.40",
      ["11.25", 5] => "0.60",
      ["10.00", 5] => "0.50",
      ["1.10", 10] => "0.15",
      ["1.10", 5] => "0.10",
      ["0.00", 10] => "0.00"
    }.each do |(price, rate), expected|
      it "rounds #{rate}% of #{price} up to #{expected}" do
        expect(described_class.parse(price).percent_rounded_up(rate).to_s).to eq(expected)
      end
    end

    it "leaves amounts already on a 0.05 step unchanged" do
      expect(described_class.parse("10.00").percent_rounded_up(10).to_s).to eq("1.00")
    end
  end

  describe "#to_s" do
    it "formats with two decimal places" do
      expect([5, 85, 1249, 10_000].map { |cents| described_class.new(cents: cents).to_s })
        .to eq(["0.05", "0.85", "12.49", "100.00"])
    end
  end
end
