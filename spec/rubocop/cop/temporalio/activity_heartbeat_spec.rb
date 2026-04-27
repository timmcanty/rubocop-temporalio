# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::ActivityHeartbeat, :config do
  it "flags an execute method with no heartbeat call" do
    expect_offense(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute
        ^^^^^^^^^^^ Activity `execute` should call `heartbeat` to support cancellation and failure detection.
          do_long_running_work
        end
      end
    RUBY
  end

  it "does not flag when heartbeat is called" do
    expect_no_offenses(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute
          Temporalio::Activity::Context.current.heartbeat
          do_long_running_work
        end
      end
    RUBY
  end

  it "does not flag when heartbeat is called anywhere in execute" do
    expect_no_offenses(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute
          do_long_running_work
          Temporalio::Activity::Context.current.heartbeat
        end
      end
    RUBY
  end

  it "does not flag non-activity classes" do
    expect_no_offenses(<<~RUBY)
      class MyService
        def execute
          do_work
        end
      end
    RUBY
  end
end
