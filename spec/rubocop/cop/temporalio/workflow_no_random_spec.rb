# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::WorkflowNoRandom, :config do
  it "flags bare rand inside a workflow" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          rand
          ^^^^ Use `Temporalio::Workflow.random.rand` instead of `rand` inside a Temporal workflow.
        end
      end
    RUBY

    expect_correction(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Temporalio::Workflow.random.rand
        end
      end
    RUBY
  end

  it "flags rand with argument inside a workflow" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          rand(10)
          ^^^^^^^^ Use `Temporalio::Workflow.random.rand` instead of `rand(10)` inside a Temporal workflow.
        end
      end
    RUBY

    expect_correction(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Temporalio::Workflow.random.rand(10)
        end
      end
    RUBY
  end

  it "flags Random.rand inside a workflow" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Random.rand
          ^^^^^^^^^^^ Use `Temporalio::Workflow.random.rand` instead of `Random.rand` inside a Temporal workflow.
        end
      end
    RUBY

    expect_correction(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Temporalio::Workflow.random.rand
        end
      end
    RUBY
  end

  it "flags SecureRandom.uuid inside a workflow" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          SecureRandom.uuid
          ^^^^^^^^^^^^^^^^^ Avoid `SecureRandom` inside a Temporal workflow; use `Temporalio::Workflow.random` instead.
        end
      end
    RUBY
  end

  it "does not flag rand outside a workflow" do
    expect_no_offenses(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute
          rand(10)
        end
      end
    RUBY
  end

  it "does not flag Temporalio::Workflow.random.rand" do
    expect_no_offenses(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Temporalio::Workflow.random.rand
        end
      end
    RUBY
  end
end
