# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::WaitForHandlersBeforeReturn, :config do
  it "flags execute with a signal handler but no all_handlers_finished? call" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        workflow_signal
        def my_signal; end

        def execute
        ^^^^^^^^^^^ Workflow `execute` should call `Temporalio::Workflow.all_handlers_finished?` before returning when signal or update handlers are defined.
          do_work
        end
      end
    RUBY
  end

  it "flags execute with an update handler but no all_handlers_finished? call" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        workflow_update
        def my_update; end

        def execute
        ^^^^^^^^^^^ Workflow `execute` should call `Temporalio::Workflow.all_handlers_finished?` before returning when signal or update handlers are defined.
          do_work
        end
      end
    RUBY
  end

  it "does not flag when all_handlers_finished? is called" do
    expect_no_offenses(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        workflow_signal
        def my_signal; end

        def execute
          do_work
          Temporalio::Workflow.wait_condition { Temporalio::Workflow.all_handlers_finished? }
        end
      end
    RUBY
  end

  it "does not flag a workflow with no signal or update handlers" do
    expect_no_offenses(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          do_work
        end
      end
    RUBY
  end
end
