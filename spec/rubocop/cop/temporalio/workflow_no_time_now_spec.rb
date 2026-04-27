# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::WorkflowNoTimeNow, :config do
  it "flags Time.now inside a workflow" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Time.now
          ^^^^^^^^ Use `Temporalio::Workflow.now` instead of `Time.now` inside a Temporal workflow.
        end
      end
    RUBY

    expect_correction(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Temporalio::Workflow.now
        end
      end
    RUBY
  end

  it "flags DateTime.now inside a workflow" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          DateTime.now
          ^^^^^^^^^^^^ Use `Temporalio::Workflow.now` instead of `DateTime.now` inside a Temporal workflow.
        end
      end
    RUBY

    expect_correction(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Temporalio::Workflow.now
        end
      end
    RUBY
  end

  it "flags Time.new with no args inside a workflow" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Time.new
          ^^^^^^^^ Use `Temporalio::Workflow.now` instead of `Time.new` inside a Temporal workflow.
        end
      end
    RUBY
  end

  it "does not flag Time.new with args (explicit time construction)" do
    expect_no_offenses(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Time.new(2024, 1, 1)
        end
      end
    RUBY
  end

  it "does not flag Time.now outside a workflow class" do
    expect_no_offenses(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute
          Time.now
        end
      end
    RUBY
  end
end
