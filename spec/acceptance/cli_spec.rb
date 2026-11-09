# frozen_string_literal: true

require "open3"
require "rbconfig"

# Runs the real executable in a separate process.
RSpec.describe "exe/checkout_tax" do # rubocop:disable RSpec/DescribeClass -- describes the executable
  let(:root) { File.expand_path("../..", __dir__) }

  def run_cli(*, stdin_data: "")
    Open3.capture3(RbConfig.ruby, File.join(root, "exe/checkout_tax"), *, stdin_data: stdin_data, chdir: root)
  end

  def expected_receipt(number) = File.read(File.join(root, "examples/basket_#{number}.txt"))

  (1..3).each do |number|
    it "prints the expected receipt for reference basket #{number}, byte for byte" do
      stdout, stderr, status = run_cli("examples/basket_#{number}.json")

      expect([stdout, stderr, status.exitstatus]).to eq([expected_receipt(number), "", 0])
    end
  end

  it "reads the basket from stdin when no file is given" do
    stdout, = run_cli(stdin_data: File.read(File.join(root, "examples/basket_2.json")))

    expect(stdout).to eq(expected_receipt(2))
  end

  it "prints the JSON response with --format json" do
    stdout, = run_cli("--format", "json", "examples/basket_1.json")

    expect(JSON.parse(stdout)).to include("sales_taxes" => "1.50", "total" => "42.32")
  end

  it "exits 1 with one line per problem for an invalid payload" do
    _, stderr, status = run_cli(stdin_data: '{"items":[{"description":"book","quantity":0}]}')

    expect([status.exitstatus, stderr.lines.first]).to eq([1, "items[0].quantity: must be greater than 0\n"])
  end

  it "prints the error envelope on stderr with --format json" do
    _, stderr, = run_cli("--format", "json", stdin_data: "{")

    expect(JSON.parse(stderr).dig("error", "code")).to eq("malformed_json")
  end

  it "exits 1 when the file doesn't exist" do
    _, stderr, status = run_cli("missing.json")

    expect([status.exitstatus, stderr]).to eq([1, "file not found: missing.json\n"])
  end

  it "exits 2 on a usage error" do
    _, _, status = run_cli("--bogus")

    expect(status.exitstatus).to eq(2)
  end
end
