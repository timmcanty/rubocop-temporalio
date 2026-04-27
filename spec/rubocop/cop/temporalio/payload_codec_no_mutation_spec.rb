# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::PayloadCodecNoMutation, :config do
  it "flags attribute assignment on a local var in encode" do
    expect_offense(<<~RUBY)
      class MyCodec < Temporalio::Converters::PayloadCodec
        def encode(payloads)
          payloads.each do |p|
            p.data = transform(p.data)
            ^^^^^^^^^^^^^^^^^^^^^^^^^^ Do not mutate payload objects in `encode`; return new payload instances instead.
          end
          payloads
        end
      end
    RUBY
  end

  it "flags attribute assignment on a local var in decode" do
    expect_offense(<<~RUBY)
      class MyCodec < Temporalio::Converters::PayloadCodec
        def decode(payloads)
          payloads.each do |p|
            p.metadata = {}
            ^^^^^^^^^^^^^^^ Do not mutate payload objects in `decode`; return new payload instances instead.
          end
          payloads
        end
      end
    RUBY
  end

  it "does not flag map returning new objects in encode" do
    expect_no_offenses(<<~RUBY)
      class MyCodec < Temporalio::Converters::PayloadCodec
        def encode(payloads)
          payloads.map { |p| Temporalio::Api::Common::V1::Payload.new(data: transform(p.data)) }
        end
      end
    RUBY
  end

  it "does not flag attribute assignment in non-codec classes" do
    expect_no_offenses(<<~RUBY)
      class MyService
        def encode(items)
          items.each { |i| i.status = :done }
        end
      end
    RUBY
  end
end
