# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::NoManualCanceledError, :config do
  it "flags raise Temporalio::Error::CanceledError" do
    expect_offense(<<~RUBY)
      raise Temporalio::Error::CanceledError
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Do not raise `Temporalio::Error::CanceledError` manually; it is a platform lifecycle event raised by the Temporal framework.
    RUBY
  end

  it "flags raise Temporalio::Error::CanceledError with a message" do
    expect_offense(<<~RUBY)
      raise Temporalio::Error::CanceledError, "cancelled"
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Do not raise `Temporalio::Error::CanceledError` manually; it is a platform lifecycle event raised by the Temporal framework.
    RUBY
  end

  it "does not flag raise Temporalio::Error::ApplicationError" do
    expect_no_offenses(<<~RUBY)
      raise Temporalio::Error::ApplicationError, "intentional"
    RUBY
  end

  it "does not flag bare raise" do
    expect_no_offenses(<<~RUBY)
      raise
    RUBY
  end
end
