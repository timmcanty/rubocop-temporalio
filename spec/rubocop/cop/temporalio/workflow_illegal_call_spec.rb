# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::WorkflowIllegalCall, :config do
  let(:config) do
    RuboCop::Config.new(
      "Temporalio/WorkflowIllegalCall" => {
        "ForbiddenCalls" => {
          "Thread" => %w[new start fork],
          "Process" => %w[fork exec spawn],
          "Kernel" => %w[fork exec system spawn],
          "GC" => "all",
          "Timeout" => "all",
          "Logger" => %w[new]
        }
      }
    )
  end

  it "flags Thread.new inside a workflow" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Thread.new { do_work }
          ^^^^^^^^^^ Avoid non-deterministic call `Thread.new` inside a Temporal workflow.
        end
      end
    RUBY
  end

  it "flags Timeout.timeout inside a workflow" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Timeout.timeout(5) { call_service }
          ^^^^^^^^^^^^^^^^^^ Avoid non-deterministic call `Timeout.timeout(5)` inside a Temporal workflow.
        end
      end
    RUBY
  end

  it "flags GC.start inside a workflow" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          GC.start
          ^^^^^^^^ Avoid non-deterministic call `GC.start` inside a Temporal workflow.
        end
      end
    RUBY
  end

  it "flags Logger.new inside a workflow" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Logger.new($stdout)
          ^^^^^^^^^^^^^^^^^^^ Avoid non-deterministic call `Logger.new($stdout)` inside a Temporal workflow.
        end
      end
    RUBY
  end

  it "does not flag illegal calls outside a workflow class" do
    expect_no_offenses(<<~RUBY)
      class MyService
        def call
          Thread.new { do_work }
        end
      end
    RUBY
  end

  it "does not flag permitted calls inside a workflow" do
    expect_no_offenses(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Temporalio::Workflow.logger.info("hello")
        end
      end
    RUBY
  end
end
