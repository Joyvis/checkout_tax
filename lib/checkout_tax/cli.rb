# frozen_string_literal: true

require "json"
require "optparse"
require_relative "../checkout_tax"

module CheckoutTax
  # Command-line adapter: reads one basket as JSON from a file or stdin and prints its receipt.
  # Returns an exit code instead of exiting, so it can be tested in-process.
  class CLI
    EXIT_OK = 0
    EXIT_INPUT_REJECTED = 1
    EXIT_USAGE = 2
    EXIT_INTERNAL_ERROR = 3
    FORMATS = %w[text json].freeze

    class UsageError < StandardError
    end

    def initialize(stdin: $stdin, stdout: $stdout, stderr: $stderr, calculator: Calculator.new,
                   max_bytes: JsonPayload::DEFAULT_MAX_BYTES)
      @stdin = stdin
      @stdout = stdout
      @stderr = stderr
      @calculator = calculator
      @max_bytes = max_bytes
    end

    def run(argv)
      options = parse(argv)
      return help if options[:help]

      execute(options)
    rescue OptionParser::ParseError, UsageError => e
      @stderr.puts(e.message, parser.banner)
      EXIT_USAGE
    end

    private

    def execute(options)
      payload = JsonPayload.parse(read_input(options[:file]), max_bytes: @max_bytes)
      @stdout.write(render(@calculator.call(payload, correlation_id: options[:correlation_id]), options[:format]))
      EXIT_OK
    rescue StandardError => e
      failure(e, options)
    end

    def failure(error, options)
      case error
      when Error then report(error, options[:format])
      when Errno::ENOENT then reject("file not found: #{options[:file]}")
      else
        @stderr.puts("internal error: #{error.class}: #{error.message}")
        EXIT_INTERNAL_ERROR
      end
    end

    def parse(argv)
      options = { format: "text" }
      files = parser(options).parse(argv)
      raise UsageError, "expected at most one file, got #{files.size}" if files.size > 1

      options.merge(file: files.first)
    end

    def parser(options = {})
      OptionParser.new do |opts|
        opts.banner = "Usage: checkout_tax [--format text|json] [--correlation-id ID] [FILE]"
        opts.on("--format FORMAT", FORMATS, "Output format: text (default) or json") { |v| options[:format] = v }
        opts.on("--correlation-id ID", "Correlation id for logs and events") { |v| options[:correlation_id] = v }
        opts.on("-h", "--help", "Show this help") { options[:help] = true }
      end
    end

    def help
      @stdout.puts(parser)
      EXIT_OK
    end

    def render(receipt, format)
      return TextFormatter.render(receipt) unless format == "json"

      "#{JSON.pretty_generate(ReceiptSerializer.call(receipt))}\n"
    end

    # Reads one byte past the limit, enough for JsonPayload to reject an oversized input without
    # loading all of it.
    def read_input(file)
      limit = @max_bytes + 1
      body = file ? File.open(file, "rb") { |io| io.read(limit) } : @stdin.read(limit)
      (body || +"").force_encoding(Encoding::UTF_8)
    end

    def report(error, format)
      return reject(JSON.pretty_generate(error.to_h)) if format == "json"
      return reject(error.message) if error.details.empty?

      reject(error.details.map { |detail| "#{detail.path}: #{detail.message}" })
    end

    def reject(lines)
      @stderr.puts(lines)
      EXIT_INPUT_REJECTED
    end
  end
end
