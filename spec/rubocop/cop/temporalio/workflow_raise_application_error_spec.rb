# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::WorkflowRaiseApplicationError, :config do
  it "flags raise RuntimeError inside a workflow rescue block" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          do_work
        rescue StandardError => e
          raise RuntimeError, "went wrong"
          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Raise `Temporalio::Error::ApplicationError` to intentionally fail a workflow; raising other exceptions causes a task retry instead.
        end
      end
    RUBY
  end

  it "does not flag raise Temporalio::Error::ApplicationError" do
    expect_no_offenses(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          do_work
        rescue StandardError => e
          raise Temporalio::Error::ApplicationError, "intentional failure"
        end
      end
    RUBY
  end

  it "does not flag bare raise (re-raise)" do
    expect_no_offenses(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          do_work
        rescue StandardError => e
          raise
        end
      end
    RUBY
  end

  it "does not flag raise outside a workflow class" do
    expect_no_offenses(<<~RUBY)
      class MyService
        def call
        rescue StandardError
          raise RuntimeError, "error"
        end
      end
    RUBY
  end
end
