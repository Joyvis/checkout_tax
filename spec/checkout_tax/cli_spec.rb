# frozen_string_literal: true

require "checkout_tax/cli"
require "stringio"

RSpec.describe CheckoutTax::CLI do
  let(:stdout) { StringIO.new }
  let(:stderr) { StringIO.new }

  def run_cli(*argv, stdin: "", calculator: CheckoutTax::Calculator.new, max_bytes: 1_000_000)
    described_class.new(stdin: stdin.is_a?(StringIO) ? stdin : StringIO.new(stdin), stdout: stdout, stderr: stderr,
                        calculator: calculator, max_bytes: max_bytes).run(argv)
  end

  it "returns 0 and prints the receipt" do
    status = run_cli(stdin: JSON.generate(build(:payload)))

    expect([status, stdout.string]).to eq([0, "1 music CD: 16.49\nSales Taxes: 1.50\nTotal: 16.49\n"])
  end

  it "passes the correlation id to the calculator" do
    calculator = instance_double(CheckoutTax::Calculator, call: CheckoutTax::Calculator.new.call(build(:payload)))
    run_cli("--correlation-id", "abc-123", stdin: JSON.generate(build(:payload)), calculator: calculator)

    expect(calculator).to have_received(:call).with(build(:payload), correlation_id: "abc-123")
  end

  it "reads no more than the byte limit plus one, then rejects the input" do
    input = StringIO.new("x" * 50)

    expect([run_cli(stdin: input, max_bytes: 10), input.pos, stderr.string])
      .to eq([1, 11, "payload is larger than 10 bytes\n"])
  end

  it "returns 2 when given more than one file" do
    expect(run_cli("a.json", "b.json")).to eq(2)
  end

  it "returns 2 for an unknown format" do
    expect(run_cli("--format", "xml")).to eq(2)
  end

  it "returns 3 and reports an internal error for a bug" do
    calculator = instance_double(CheckoutTax::Calculator)
    allow(calculator).to receive(:call).and_raise(NoMethodError, "boom")

    expect([run_cli(stdin: "{}", calculator: calculator), stderr.string])
      .to eq([3, "internal error: NoMethodError: boom\n"])
  end

  it "prints usage with --help and returns 0" do
    expect([run_cli("--help"), stdout.string]).to match([0, /Usage: checkout_tax/])
  end
end
